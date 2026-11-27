// MANUAL checkpoint 6.1. In-memory SQL fixtures only; never connects to Cloud.
// Run by project owner; this file does not claim HTTP Auth or UI verification.
import { PGlite } from "npm:@electric-sql/pglite@0.5.15";

Deno.test("6.1 + 6.3 permission workflow, private evidence and integrity", async () => {
  const db = await PGlite.create();
  let assertions = 0;
  const check = (value: unknown, label: string) => {
    if (!value) throw new Error(label);
    assertions++;
  };
  const ids = Array.from({ length: 6 }, (_, i) => `10000000-0000-4000-8000-00000000000${i + 1}`);
  const sid = (id: string) => id.replace("-4000-", "-5000-");
  const scalar = async (sql: string, params: unknown[] = []) =>
    (await db.query<{ v: unknown }>(sql, params)).rows[0].v;
  const login = async (id: string) => {
    await db.exec("reset role");
    await db.query("select set_config('request.jwt.claims',$1,false)",
      [JSON.stringify({ sub: id, session_id: sid(id), role: "authenticated" })]);
    await db.exec("set role authenticated");
  };
  const command = async (action: string | null, data: Record<string, unknown>) =>
    await scalar("select public.m2_permission_command($1,$2::jsonb) v", [action, JSON.stringify(data)]) as Record<string, unknown>;
  const inbox = async () => await scalar("select public.m2_permission_inbox() v") as Record<string, Record<string, unknown>[]>;
  const denied = async (operation: () => Promise<unknown>, code: string, label: string) => {
    try { await operation(); } catch (e) {
      check((e as { code?: string }).code === code, `${label}: ${String(e)}`);
      return;
    }
    throw new Error(`${label}: operation unexpectedly succeeded`);
  };
  try {
    const baseline = await Deno.readTextFile(new URL("m1_biodata_sql_test.ts", import.meta.url));
    const infrastructure = baseline.match(/await db\.exec\(`([\s\S]*?)`\);/);
    if (!infrastructure) throw new Error("Missing infrastructure fixture");
    await db.exec(infrastructure[1]);
    await db.exec(`alter table auth.users add column email_confirmed_at timestamptz default now(),
      add column deleted_at timestamptz, add column banned_until timestamptz;
      create table auth.mfa_factors(id uuid default gen_random_uuid(),user_id uuid references auth.users,status text);`);
    // Load dependencies only; no previous test suites are invoked.
    const dependencies = [
      "20261030080557_student_profiles", "20261031082535_session_rpc_boundaries",
      "20261101020002_student_biodata_sections", "20261102071019_password_reset_otp",
      "20261109204541_m1_biodata_profile_transaction", "20261110032150_m1_biodata_conflict_http409",
      "20261110033954_m1_private_file_gateway", "20261117054431_m2_academic_workflow",
      "20261117054456_m2_demo_seed_helper", "20261117054854_m2_query_indexes",
      "20261117105927_m2_staff_context", "20261117111936_m2_demo_staff_email_guard",
      "20261118033204_m2_staff_short_nip", "20261122081130_m2_server_clock",
    ];
    for (const name of dependencies) {
      await db.exec(await Deno.readTextFile(new URL(`../supabase/migrations/${name}.sql`, import.meta.url)));
    }
    for (let i = 0; i < ids.length; i++) {
      const role = i === 0 || i === 5 ? "student" : i === 3 ? "bap" : "lecturer";
      // Synthetic UUIDs in memory. Herman/Yanto names test explicit mapping resolution.
      const name = i === 1 ? "Herman" : i === 3 ? "Yanto" : `Fixture ${i}`;
      await db.query("insert into auth.users(id) values($1)", [ids[i]]);
      await db.query("insert into public.profiles(id,full_name,role,is_enabled) values($1,$2,$3,true)", [ids[i],name,role]);
      await db.query("insert into auth.sessions(id,user_id,created_at,updated_at) values($1,$2,now(),now())", [sid(ids[i]),ids[i]]);
      await db.query("insert into private.app_sessions(session_id,user_id,started_at,expires_at) values($1,$2,now(),now()+interval '1 hour')", [sid(ids[i]),ids[i]]);
    }
    for (const i of [0,5]) {
      await db.query("insert into public.students(user_id,nim,university,faculty,program) values($1,$2,'Fixture','Fixture','Teknik Informatika')",
        [ids[i], i === 0 ? "20240801001" : "99999990006"]);
      await db.query("select private.m2_seed_dante($1,'MKU102')", [ids[i]]);
    }
    await db.query("insert into private.m2_staff_identities(user_id,login_id) values($1,'0221028503'),($2,'112233')", [ids[1],ids[3]]);
    const historyTables = ["profiles","students","m2_krs","m2_krs_items","m2_invoices","m2_installments","m2_payments",
      "m2_allocations","m2_events","m2_offerings","m2_notifications","m2_equivalences","m2_registrations","m2_leave_requests"];
    const fingerprint = async (t: string) => await scalar(`select md5(coalesce(string_agg(to_jsonb(t)::text,'|' order by to_jsonb(t)::text),'')) v from public.${t} t`);
    const before = await Promise.all(historyTables.map(fingerprint));
    let migration: URL | undefined;
    for await (const entry of Deno.readDir(new URL("../supabase/migrations/", import.meta.url))) {
      if (entry.name.endsWith("_m2_class_permissions.sql")) migration = new URL(`../supabase/migrations/${entry.name}`, import.meta.url);
    }
    if (!migration) throw new Error("Missing permission migration");
    await db.exec("begin;" + await Deno.readTextFile(migration) + ";commit;");
    check(await scalar("select count(*)::int v from private.m2_permission_advisors") === 1, "known PA mapped");
    check(await scalar("select count(*)::int v from private.m2_permission_monitors") === 1, "known BAP mapped");
    check(await scalar("select count(*)::int v from private.m2_permission_instructors") === 0, "no invented instructor");
    const offering = "2026-1-regular-CSF101";
    const event1 = await scalar("select id v from public.m2_events where offering_id=$1 and meeting=1 and kind='class'", [offering]);
    const event2 = await scalar("select id v from public.m2_events where offering_id=$1 and meeting=2 and kind='class'", [offering]);
    const event3 = await scalar("select id v from public.m2_events where offering_id=$1 and meeting=3 and kind='class'", [offering]);
    const requestKey = "20000000-0000-4000-8000-000000000001";
    await login(ids[0]);
    check((await inbox()).choices.length === 98, "choices from seven approved courses, fourteen meetings");
    await denied(() => command(null,{}), "22023", "unknown action");
    await denied(() => command("create", { attachments: [] }), "22023", "unsupported attachment explicit");
    await denied(() => command("create", { request_key: requestKey, event_id:"unknown", reason:"Alasan fixture" }), "42501", "unowned event rejected");
    const draft = await command("create", { request_key:requestKey,event_id:event1,reason:"Alasan fixture" });
    check((await command("create",{request_key:requestKey,event_id:event1,reason:"Alasan fixture"})).id===draft.id, "retry same id");
    await denied(() => command("create",{request_key:requestKey,event_id:event1,reason:"Berubah"}), "22023", "retry conflict");
    await denied(() => command("submit",{id:draft.id,version:1}), "22023", "missing instructor blocks submission");
    await login(ids[1]);
    check((await inbox()).requests.length===0, "PA cannot read draft");
    await db.exec("reset role");
    await db.query("insert into private.m2_permission_instructors(offering_id,instructor_id,assignment_basis) values($1,$2,'Isolated SQL fixture only')", [offering,ids[2]]);
    await db.query("insert into private.m2_staff_identities(user_id,login_id,email_delivery_enabled) values($1,'0314119001',false)", [ids[2]]);
    await login(ids[2]);
    check((await scalar("select public.m2_staff_identity() v") as Record<string,unknown>).login_id==='0314119001', "permit-only lecturer login identity");
    await db.exec("reset role");
    check(await scalar("select count(*)::int v from private.m2_staff where user_id=$1",[ids[2]])===0,"no added finance/academic privileges");
    await login(ids[0]);
    const submitted = await command("submit",{id:draft.id,version:1});
    check(submitted.status==='pending_pa' && submitted.version===2, "submitted to PA");
    await login(ids[2]);
    check((await inbox()).requests.length===1, "instructor reads before PA decision");
    await denied(() => command("decide_instructor",{id:draft.id,version:2,decision:"approve",reason:"Diperiksa"}), "42501", "instructor waits PA");
    await login(ids[3]);
    check((await inbox()).requests.length===1, "BAP monitoring inbox");
    await denied(() => command("decide_pa",{id:draft.id,version:2,decision:"approve",reason:"Diperiksa"}), "42501", "BAP cannot approve");
    for (const outsider of [ids[4],ids[5]]) {
      await login(outsider);
      check((await inbox()).requests.length===0, "unassigned actor inbox empty");
      check(await scalar("select count(*)::int v from public.m2_permission_requests")===0, "RLS hides other requests");
      await denied(() => command("decide_pa",{id:draft.id,version:2,decision:"approve",reason:"Diperiksa"}), "42501", "unassigned actor decision denied");
    }
    await login(ids[1]);
    check((await command("decide_pa",{id:draft.id,version:2,decision:"approve",reason:"Bukti sesuai"})).status==='pending_instructor', "PA approves first");
    await denied(() => command("decide_pa",{id:draft.id,version:2,decision:"approve",reason:"Ulang"}), "PT409", "stale decision blocked");
    await login(ids[2]);
    check((await command("decide_instructor",{id:draft.id,version:3,decision:"approve",reason:"Izin diterima"})).status==='approved', "instructor final approval");
    await denied(() => command("decide_instructor",{id:draft.id,version:4,decision:"reject",reason:"Ubah hasil"}), "42501", "final immutable");
    await db.exec("reset role");
    check(await scalar("select count(*)::int v from public.m2_permission_audit where request_id=$1",[draft.id])===4, "audit once per version");
    check(await scalar("select count(*)::int v from public.m2_permission_notifications where request_id=$1",[draft.id])===12, "four participants, three transitions");
    await login(ids[0]);
    const notices=(await inbox()).notifications;
    await command("read_notification",{id:notices[0].id});
    check((await inbox()).notifications.find(n=>n.id===notices[0].id)?.read_at != null, "read status persists");
    const retry=await command("create",{request_key:"20000000-0000-4000-8000-000000000002",event_id:event1,reason:"Surat kedua"});
    await denied(()=>command("submit",{id:retry.id,version:1}),"23505","duplicate approved meeting blocked");
    const rejected=await command("create",{request_key:"20000000-0000-4000-8000-000000000003",event_id:event2,reason:"Alasan kedua"});
    await command("submit",{id:rejected.id,version:1});
    await login(ids[1]);
    check((await command("decide_pa",{id:rejected.id,version:2,decision:"reject",reason:"Bukti tidak sesuai"})).status==='rejected_pa', "PA rejection terminal");
    await login(ids[2]);
    await denied(()=>command("decide_instructor",{id:rejected.id,version:3,decision:"approve",reason:"Mencoba ulang"}),"42501","PA rejection cannot bypass");
    await login(ids[0]);
    const instructorReject=await command("create",{request_key:"20000000-0000-4000-8000-000000000004",event_id:event3,reason:"Alasan ketiga"});
    await command("submit",{id:instructorReject.id,version:1});
    await login(ids[1]);
    await command("decide_pa",{id:instructorReject.id,version:2,decision:"approve",reason:"Sesuai"});
    await login(ids[2]);
    check((await command("decide_instructor",{id:instructorReject.id,version:3,decision:"reject",reason:"Tidak disetujui"})).status==='rejected_instructor', "instructor rejection");
    await denied(()=>db.exec("update public.m2_permission_requests set reason='Tampered'"),"42501","direct edits denied");
    await denied(()=>db.exec("insert into private.m2_permission_monitors select * from private.m2_permission_monitors"),"42501","assignment spoof denied");
    await denied(()=>db.exec("select private.m2_permission_record(null,'instructor','approved','Spoof')"),"42501","audit helper denied");
    // 6.3: additive migration in the same disposable database. No Cloud writes.
    await db.exec("reset role; alter table storage.objects add column metadata jsonb;");
    let evidenceMigration: URL | undefined;
    for await (const entry of Deno.readDir(new URL('../supabase/migrations/', import.meta.url))) {
      if (entry.name.endsWith('_m2_permission_evidence.sql')) evidenceMigration = new URL(`../supabase/migrations/${entry.name}`, import.meta.url);
    }
    if (!evidenceMigration) throw new Error('Missing evidence migration');
    await db.exec('begin;' + await Deno.readTextFile(evidenceMigration) + ';commit;');
    const fileCommand = async (action: string, data: Record<string, unknown>) =>
      await scalar('select public.m2_permission_file($1,$2::jsonb) v', [action, JSON.stringify(data)]) as Record<string, unknown>;
    check(await scalar("select not public and file_size_limit=524288 v from storage.buckets where id='permission-evidence'") === true, 'private bounded bucket');
    check(await scalar("select relrowsecurity v from pg_class where oid='public.m2_permission_files'::regclass") === true, 'file RLS');
    check(await scalar("select count(*)::int v from pg_policies where schemaname='storage' and tablename='objects' and policyname='permission_evidence_gateway_only' and permissive='RESTRICTIVE'") === 1, 'gateway-only Storage');
    await login(ids[0]);
    const event4 = await scalar("select id v from public.m2_events where offering_id=$1 and meeting=4 and kind='class'", [offering]);
    const attachmentDraft = await command('create', { request_key: '30000000-0000-4000-8000-000000000001', event_id: event4, reason: 'Bukti fixture' });
    const upload = { request_id: attachmentDraft.id, version: 1, upload_key: '40000000-0000-4000-8000-000000000001',
      file_name: 'bukti.pdf', mime_type: 'application/pdf', size_bytes: 12, sha256: 'a'.repeat(64) };
    const reserved = await fileCommand('reserve', upload);
    check(reserved.state === 'pending' && reserved.request_version === 2, 'reservation advances version');
    check((await fileCommand('reserve', upload)).id === reserved.id, 'same upload key idempotent');
    await denied(() => fileCommand('reserve', { ...upload, file_name: 'other.pdf' }), 'PT409', 'upload key cannot change content');
    await denied(() => command('submit', { id: attachmentDraft.id, version: 2 }), '22023', 'pending upload blocks submit');
    const finish = { request_id: attachmentDraft.id, version: 2, id: reserved.id };
    await denied(() => fileCommand('finish', finish), '22023', 'no object cannot finish');
    await denied(() => db.exec("update public.m2_permission_files set state='ready'"), '42501', 'cannot spoof metadata');
    await denied(() => db.exec("insert into storage.objects(bucket_id,name) values('permission-evidence','fake')"), '42501', 'cannot bypass gateway');
    await db.exec('reset role');
    await db.query("insert into storage.objects(bucket_id,name,metadata) values('permission-evidence',$1,$2::jsonb)",
      [reserved.path, JSON.stringify({ size: 12, mimetype: 'application/pdf' })]);
    await login(ids[1]);
    check(await scalar('select count(*)::int v from public.m2_permission_files') === 0, 'PA cannot read draft files');
    await denied(() => fileCommand('finish', finish), '42501', 'PA cannot finish owner upload');
    await login(ids[0]);
    await denied(() => fileCommand('finish', { ...finish, version: 1 }), 'PT409', 'stale attachment version');
    const ready = await fileCommand('finish', finish);
    check(ready.state === 'ready' && ready.request_version === 3, 'object verified and finalized');
    check((await fileCommand('finish', finish)).request_version === 3, 'finish retry does not duplicate');
    const second = await fileCommand('reserve', { ...upload, version: 3, upload_key: '40000000-0000-4000-8000-000000000002' });
    const cancel = { request_id: attachmentDraft.id, id: second.id, version: 4 };
    check((await fileCommand('cancel', cancel)).state === 'cancelled', 'owner cancels pending');
    check((await fileCommand('cancel', cancel)).request_version === 5, 'cancel retry stable');
    await denied(() => fileCommand('finish', { ...cancel, version: 5 }), '22023', 'cancelled cannot finish');
    check(await scalar('select count(*)::int v from public.m2_permission_files') === 1, 'cancelled hidden');
    await command('submit', { id: attachmentDraft.id, version: 5 });
    await denied(() => fileCommand('cancel', { request_id: attachmentDraft.id, id: ready.id, version: 6 }), 'PT409', 'submitted evidence immutable');
    for (const actor of [ids[1], ids[2], ids[3]]) {
      await login(actor);
      check((await inbox()).attachments.length === 1, 'scoped participant reads submitted evidence');
      await denied(() => fileCommand('reserve', upload), '42501', 'recipient cannot attach');
    }
    for (const actor of [ids[4], ids[5]]) {
      await login(actor);
      check((await inbox()).attachments.length === 0, 'outsider cannot read evidence');
    }
    await db.exec('reset role; set role anon');
    await denied(() => fileCommand('reserve', upload), '42501', 'anon file RPC denied');
    await db.exec("reset role");
    await db.query("update private.m2_permission_instructors set active=false where offering_id=$1",[offering]);
    await login(ids[2]);
    check((await inbox()).requests.length===0, "revoked mapping loses access");
    check((await inbox()).attachments.length===0, 'revoked mapping hides evidence');
    await db.exec("reset role");
    await db.query("update private.app_sessions set expires_at=now()-interval '1 second' where user_id=$1",[ids[0]]);
    await login(ids[0]);
    await denied(()=>inbox(),"42501","expired session blocked");
    check(await scalar("select count(*)::int v from public.m2_permission_requests")===0,"expired session RLS");
    check(await scalar('select count(*)::int v from public.m2_permission_files')===0,'expired session hides files');
    await db.exec("reset role; set role anon");
    await denied(()=>inbox(),"42501","anon RPC blocked");
    await db.exec("reset role");
    for (const [i,t] of historyTables.entries()) check(await fingerprint(t)===before[i], `unchanged legacy ${t}`);
    console.log(`${assertions} SQL assertions PASS; all data confined to ephemeral fixtures.`);
  } finally { await db.close(); }
});

// F-01: owner-run, disposable PostgreSQL only. No network/Cloud connection.
import { PGlite } from "npm:@electric-sql/pglite@0.5.15";

Deno.test("F-01: publication, realization, permission choices and role boundaries", async () => {
  const db = await PGlite.create();
  let assertions = 0;
  const check = (value: unknown, label: string) => {
    if (!value) throw new Error(label);
    assertions++;
  };
  const ids = Array.from({ length: 6 }, (_, i) => `60000000-0000-4000-8000-00000000000${i + 1}`);
  const sid = (id: string) => id.replace("-4000-", "-5000-");
  const scalar = async (sql: string, args: unknown[] = []) =>
    (await db.query<{ v: unknown }>(sql, args)).rows[0].v;
  const login = async (id: string) => {
    await db.exec("reset role");
    await db.query("select set_config('request.jwt.claims',$1,false)",
      [JSON.stringify({ sub: id, session_id: sid(id), role: "authenticated" })]);
    await db.exec("set role authenticated");
  };
  const denied = async (operation: () => Promise<unknown>, label: string) => {
    try { await operation(); } catch (e) {
      check((e as { code?: string }).code === "42501", `${label}: ${String(e)}`);
      return;
    }
    throw new Error(`${label}: unexpectedly allowed`);
  };
  type Row = Record<string, unknown>;
  const schedule = async (period = "2026-1") =>
    await scalar("select public.m2_schedule($1) v", [period]) as Row[];
  const inbox = async () => await scalar("select public.m2_permission_inbox() v") as Record<string, Row[]>;
  const create = async (event: string) => await scalar("select public.m2_permission_command('create',$1::jsonb) v",
    [JSON.stringify({ event_id: event, request_key: crypto.randomUUID(), reason: "Isolated F-01 fixture" })]) as Row;
  try {
    const baseline = await Deno.readTextFile(new URL("m1_biodata_sql_test.ts", import.meta.url));
    const infrastructure = baseline.match(/await db\.exec\(`([\s\S]*?)`\);/);
    if (!infrastructure) throw new Error("Missing infrastructure fixture");
    await db.exec(infrastructure[1]);
    await db.exec(`alter table auth.users add column email_confirmed_at timestamptz default now(),
      add column deleted_at timestamptz, add column banned_until timestamptz;
      create table auth.mfa_factors(id uuid default gen_random_uuid(),user_id uuid references auth.users,status text);`);
    const migrations = new URL("../supabase/migrations/", import.meta.url);
    const names: string[] = [];
    for await (const entry of Deno.readDir(migrations)) {
      if (entry.name.endsWith(".sql")) names.push(entry.name);
    }
    const correction = names.filter((n) => n.endsWith("_m2_event_visibility.sql"));
    check(correction.length === 1, "one F-01 migration");
    // Reproduce deployed dependencies only, without running any previous suites.
    for (const name of names.sort()) {
      if (name > "20261122081130_m2_server_clock.sql") continue;
      await db.exec(await Deno.readTextFile(new URL(name, migrations)));
    }
    for (let i = 0; i < ids.length; i++) {
      const role = i === 0 || i === 5 ? "student" : i === 3 ? "bap" : "lecturer";
      const name = i === 1 ? "Herman" : i === 3 ? "Yanto" : `F01 fixture ${i}`;
      await db.query("insert into auth.users(id) values($1)", [ids[i]]);
      await db.query("insert into public.profiles(id,full_name,role,is_enabled) values($1,$2,$3,true)", [ids[i], name, role]);
      await db.query("insert into auth.sessions(id,user_id,created_at,updated_at) values($1,$2,now(),now())", [sid(ids[i]), ids[i]]);
      await db.query("insert into private.app_sessions(session_id,user_id,started_at,expires_at) values($1,$2,now(),now()+interval '1 hour')", [sid(ids[i]), ids[i]]);
    }
    for (const i of [0, 5]) {
      await db.query("insert into public.students(user_id,nim,university,faculty,program) values($1,$2,'Fixture','Fixture','Teknik Informatika')",
        [ids[i], i === 0 ? "20240801001" : "90000000005"]);
    }
    await db.query("select private.m2_seed_dante($1,'MKU102')", [ids[0]]);
    await db.query("insert into private.m2_staff_identities(user_id,login_id) values($1,'0221028503'),($2,'112233')", [ids[1], ids[3]]);
    await db.query("insert into private.m2_staff(user_id,permission) values($1,'academic'),($2,'finance')", [ids[1], ids[3]]);
    await db.exec(await Deno.readTextFile(new URL("20261126132050_m2_class_permissions.sql", migrations)));
    await db.exec("alter table storage.objects add column metadata jsonb");
    await db.exec(await Deno.readTextFile(new URL("20261127002839_m2_permission_evidence.sql", migrations)));
    const offering = "2026-1-regular-CSF101";
    await db.query("insert into private.m2_permission_instructors(offering_id,instructor_id,assignment_basis) values($1,$2,'Isolated fixture')", [offering, ids[2]]);
    // Operational clock path; all changes below remain in this disposable DB.
    await db.exec("update public.m2_registrations set clock_mode='server',demo_now=null");
    const events = (await db.query<{ id: string }>("select id from public.m2_events where offering_id=$1 and kind='class' order by meeting limit 4", [offering])).rows;
    const [hidden, future, past, cancelled] = events.map((e) => e.id);
    await db.query("update public.m2_events set published_at=now()+interval '2 days' where id=$1", [hidden]);
    await db.query("update public.m2_events set published_at=now()-interval '1 day',realization='FUTURE SECRET',realized_at=now()+interval '1 day' where id=$1", [future]);
    await db.query("update public.m2_events set published_at=now()-interval '1 day',realization='Recorded realization',realized_at=now()-interval '1 hour' where id=$1", [past]);
    await db.query("update public.m2_events set published_at=now()-interval '1 day',cancelled=true where id=$1", [cancelled]);
    const protectedTables = ["profiles", "students", "m2_krs", "m2_krs_items", "m2_registrations", "m2_events", "m2_payments", "m2_allocations"];
    const fingerprints = async () => await Promise.all(protectedTables.map((t) => scalar(
      `select md5(coalesce(string_agg(to_jsonb(t)::text,'|' order by to_jsonb(t)::text),'')) v from public.${t} t`)));
    const before = await fingerprints();
    await login(ids[0]);
    check(await scalar("select exists(select 1 from public.m2_events where id=$1) v", [hidden]) === true,
      "baseline reproduces unpublished table exposure");
    check(await scalar("select realization v from public.m2_events where id=$1", [future]) === "FUTURE SECRET",
      "baseline reproduces future realization exposure");
    await db.exec("reset role");
    await db.exec("begin;" + await Deno.readTextFile(new URL(correction[0], migrations)) + ";commit;");
    check(JSON.stringify(await fingerprints()) === JSON.stringify(before), "migration preserves academic/account/financial rows");
    check(await scalar("select relrowsecurity v from pg_class where oid='public.m2_events'::regclass") === true, "RLS remains enabled");
    await login(ids[0]);
    await db.exec("begin read only");
    const visible = await schedule();
    await inbox();
    await db.exec("commit");
    check(!visible.some((e) => e.id === hidden), "unpublished excluded");
    check(visible.some((e) => e.id === future && e.realization === null && e.realized_at === null), "both future realization fields redacted");
    check(visible.some((e) => e.id === past && e.realization === "Recorded realization" && e.realized_at != null), "past realization retained");
    check(visible.some((e) => e.id === cancelled && e.cancelled === true), "published cancellation retained for external calendar updates");
    check((await schedule("unowned-period")).length === 0, "unowned period empty");
    const choices = (await inbox()).choices;
    check(await scalar("select (public.m2_permission_inbox()->>'attachments_supported')::boolean v") === true,
      "existing public private-evidence wrapper retained");
    check(!choices.some((e) => e.event_id === hidden || e.event_id === cancelled), "permission choices hide unpublished/cancelled");
    await denied(() => create(hidden), "guessing unpublished id cannot create permission");
    const draft = await create(future);
    // A draft made while published must be rechecked if publication is withdrawn.
    // Rollback restores the fixture exactly, including its publication timestamp.
    await db.exec("begin; reset role");
    await db.query("update public.m2_events set published_at=now()+interval '2 days' where id=$1", [future]);
    await login(ids[0]);
    await denied(() => scalar("select public.m2_permission_command('submit',$1::jsonb) v",
      [JSON.stringify({ id: draft.id, version: 1 })]), "unpublished existing draft cannot submit");
    await db.exec("rollback");
    await scalar("select public.m2_permission_command('submit',$1::jsonb) v", [JSON.stringify({ id: draft.id, version: 1 })]);
    await db.exec("reset role");
    check(JSON.stringify(await fingerprints()) === JSON.stringify(before), "read RPCs and permission workflow do not alter academic rows");
    for (const i of [1, 2, 3]) {
      await login(ids[i]);
      check((await inbox()).requests.some((r) => r.id === draft.id), "assigned PA/instructor/BAP retains inbox");
      await denied(() => schedule(), "staff cannot use student schedule as global reader");
    }
    await login(ids[1]);
    check(((await scalar("select public.m2_review($1,'2026-1') v", [ids[0]]) as { events: Row[] }).events).some((e) => e.id === hidden), "authorized academic staff retains unpublished review");
    await login(ids[3]);
    check(((await scalar("select public.m2_review($1,'2026-1') v", [ids[0]]) as { events: Row[] }).events).length === 0, "finance/BAP role does not gain academic event review");
    for (const i of [2, 4, 5]) {
      await login(ids[i]);
      await denied(() => scalar("select public.m2_review($1,'2026-1') v", [ids[0]]), "unprivileged actor cannot use staff review");
    }
    await login(ids[5]);
    check((await schedule()).length === 0 && (await inbox()).requests.length === 0, "other student gets no owner's events/permission");
    await login(ids[4]);
    check((await inbox()).requests.length === 0, "unassigned lecturer gets no permission");
    await denied(() => schedule(), "unassigned lecturer cannot read student projection");
    for (const id of ids) {
      await login(id);
      await denied(() => db.exec("select * from public.m2_events"), "raw table denied for every authenticated role");
      await denied(() => db.exec("select realization,realized_at from public.m2_events"), "explicit sensitive columns denied");
    }
    await db.exec("reset role; set role anon");
    await denied(() => schedule(), "anon schedule denied");
    await denied(() => inbox(), "anon inbox denied");
    await denied(() => db.exec("select * from public.m2_events"), "anon table denied");
    await db.exec("reset role");
    // Compare safe snapshot used by calendar/notifications with the chat read API.
    await login(ids[0]);
    const snapshot = await scalar("select public.m2_snapshot('2026-1') v") as { events: Row[] };
    check(!snapshot.events.some((e) => e.id === hidden), "snapshot publication agrees");
    check(snapshot.events.some((e) => e.id === future && e.realization === null && e.realized_at === null), "snapshot redaction agrees");
    await db.exec("reset role");
    await db.query("update private.app_sessions set expires_at=now()-interval '1 second' where user_id=$1", [ids[0]]);
    await login(ids[0]);
    await denied(() => schedule(), "expired session blocked");
    await denied(() => inbox(), "expired permission choices blocked");
    console.log(`${assertions} F-01 assertions PASS (in-memory only).`);
  } finally { await db.close(); }
});

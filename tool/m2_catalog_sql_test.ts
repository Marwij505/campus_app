// SQL-only preflight, isolated in memory. Real M1 session/RLS is checked in Cloud.
import { PGlite } from "npm:@electric-sql/pglite@0.5.15";

Deno.test("5B reference catalog migration, retry, constraints and read contract", async () => {
  const db = await PGlite.create();
  let checks = 0;
  const check = (v: unknown, label: string) => {
    if (!v) throw new Error(label);
    checks++;
  };
  const scalar = async (sql: string) => (await db.query<{ v: unknown }>(sql)).rows[0].v;
  const denied = async (sql: string, code: string) => {
    await db.exec("begin");
    try {
      await db.exec(sql);
      throw new Error("Expected rejection");
    } catch (e) {
      check((e as { code?: string }).code === code, `reject ${code}: ${String(e).slice(0,160)}`);
    } finally { await db.exec("rollback"); }
  };
  try {
    await db.exec(`create schema private; create schema auth;
      create role anon; create role authenticated;
      grant usage on schema public,private,auth to authenticated;
      grant usage on schema public to anon;
      create function auth.uid() returns uuid language sql as $$select null::uuid$$;
      create function private.profile_session_valid() returns boolean language sql stable as
        $$select coalesce(current_setting('test.session',true),'false')='true'$$;
      create table public.profiles(id uuid primary key);
      create table public.m2_courses(code text primary key,curriculum text,name text,credits integer,semester integer,
        required boolean,alternative_group text,prerequisites text[]);
      create table public.m2_equivalences(user_id uuid,source_course text,target_course text,decision text);
      alter table public.m2_equivalences enable row level security;
      create policy own_read on public.m2_equivalences for select to authenticated
        using(user_id=(select auth.uid()) and (select private.profile_session_valid()));
      grant select on public.m2_equivalences to authenticated;`);
    const csv = await Deno.readTextFile(new URL("../docs/m2_5a/cloud_catalog_20261124.csv", import.meta.url));
    for (const line of csv.trim().split(/\r?\n/).slice(1)) {
      const c = line.split(","); // This reviewed baseline has no quoted comma fields.
      check(c.length === 9, "baseline CSV shape");
      await db.query("insert into public.m2_courses values($1,$2,$3,$4,$5,$6,$7,'{}')",
        [c[1], c[0], c[2], Number(c[3]), Number(c[4]), c[5]==="True", c[6] || null]);
    }
    let path: URL | undefined;
    for await (const e of Deno.readDir(new URL("../supabase/migrations/", import.meta.url))) {
      if (e.name.endsWith("_m2_reference_catalog.sql")) path = new URL(`../supabase/migrations/${e.name}`, import.meta.url);
    }
    if (!path) throw new Error("Missing catalog migration");
    const sql = await Deno.readTextFile(path);
    await db.exec("begin;" + sql + ";commit;");
    check(await scalar("select count(*)::int v from public.m2_catalog_courses") === 309, "309 courses");
    check(await scalar("select count(*)::int v from public.m2_catalog_evidence") === 442, "442 observations");
    check(await scalar("select count(*)::int v from public.m2_catalog_selection_members") === 11, "religion group members");
    check(await scalar("select count(*)::int v from public.m2_catalog_equivalence_rules") === 0, "no invented rules");
    check(await scalar("select count(distinct c.name)::int v from public.m2_catalog_courses c join public.m2_curricula v on v.id=c.curriculum_id where c.code='CSF101' and v.year in (2022,2026)") === 2, "same code preserves distinct meaning");
    const digest = "select md5(string_agg(to_jsonb(c)::text,'|' order by c.id)) v from public.m2_catalog_courses c";
    const before = await scalar(digest);
    await db.exec("begin;-- DATA_BEGIN:" + sql.split("-- DATA_BEGIN:")[1] + ";commit;");
    check(await scalar(digest) === before, "retry preserves UUID and contents");
    await denied("insert into public.m2_catalog_courses(curriculum_id,code,name,credits,semester,required,evidence_status) select id,'TEST','Test',0,1,true,'document_observed' from public.m2_curricula limit 1", "23514");
    await denied("insert into public.m2_catalog_courses(curriculum_id,code,name,credits,semester,required,evidence_status) select id,'TEST','Test',3,10,true,'document_observed' from public.m2_curricula limit 1", "23514");
    await denied("insert into public.m2_catalog_evidence values(gen_random_uuid(),'P1',1,'{}')", "23503");
    await denied("insert into public.m2_catalog_courses(curriculum_id,code,name,credits,semester,required,evidence_status) select curriculum_id,code,name,credits,semester,required,evidence_status from public.m2_catalog_courses limit 1", "23505");
    await denied(`insert into public.m2_catalog_selection_members select g.curriculum_id,g.code,c.id,'alternative'
      from public.m2_catalog_selection_groups g cross join public.m2_catalog_courses c
      where c.curriculum_id<>g.curriculum_id and c.catalog_role='course' limit 1`, "23503");
    // Publishing incomplete rules must fail at deferred constraint evaluation.
    await denied(`insert into public.profiles values('11111111-1111-4111-8111-111111111111');
      insert into public.m2_catalog_equivalence_rules(source_curriculum_id,target_curriculum_id,source_id,source_page,reference,conditions,valid_from,status,approved_by,approved_at)
      select a.id,b.id,'P1',1,'TEST','{}','2026-01-01','verified','11111111-1111-4111-8111-111111111111',now()
      from public.m2_curricula a,public.m2_curricula b where a.year=2022 and b.year=2026;
      set constraints all immediate`, "23514");
    const draft = `insert into public.m2_catalog_equivalence_rules(source_curriculum_id,target_curriculum_id,source_id,source_page,reference,conditions,valid_from)
      select a.id,b.id,'P1',1,'TEST','{}','2026-01-01' from public.m2_curricula a,public.m2_curricula b where a.year=2022 and b.year=2026;`;
    await denied(draft + `insert into public.m2_catalog_equivalence_members select r.id,'source',c.id
      from public.m2_catalog_equivalence_rules r join public.m2_catalog_courses c on c.curriculum_id=r.target_curriculum_id limit 1;
      set constraints all immediate`, "23514");
    await db.exec("begin;" + draft + `
      insert into public.m2_catalog_equivalence_members select r.id,'source',c.id from public.m2_catalog_equivalence_rules r
        join public.m2_catalog_courses c on c.curriculum_id=r.source_curriculum_id where c.code in ('CSF101','CSF102');
      insert into public.m2_catalog_equivalence_members select r.id,'target',c.id from public.m2_catalog_equivalence_rules r
        join public.m2_catalog_courses c on c.curriculum_id=r.target_curriculum_id where c.code='CSF101';
      set constraints all immediate;`);
    check(await scalar("select member_signature is not null v from public.m2_catalog_equivalence_rules") === true, "many-to-one signature");
    await db.exec("savepoint duplicate_rule");
    try {
      await db.exec(draft.replace("'TEST'", "'DUPLICATE'") + `
        insert into public.m2_catalog_equivalence_members select r.id,m.side,m.course_id
          from public.m2_catalog_equivalence_rules r cross join public.m2_catalog_equivalence_members m
          where r.reference='DUPLICATE';`);
      throw new Error("Duplicate member set accepted");
    } catch (e) { check((e as {code?:string}).code === '23505', "duplicate rule member set rejected"); }
    await db.exec("rollback to savepoint duplicate_rule; rollback;");
    await denied("update public.m2_catalog_courses set name='Changed' where code='CSF101';-- DATA_BEGIN:" + sql.split("-- DATA_BEGIN:")[1], "P0001");
    await db.exec("set role authenticated");
    check(await scalar("select count(*)::int v from public.m2_catalog_courses") === 0, "invalid session sees no catalog");
    await denied("select public.m2_reference_catalog(2026)", "42501");
    await db.exec("select set_config('test.session','true',false)");
    check(await scalar("select jsonb_array_length(public.m2_reference_catalog(2026)->'courses') v") === 23, "read RPC 2026");
    check(await scalar("select jsonb_array_length(public.m2_reference_catalog(2022)->'courses') v") === 71, "read RPC 2022");
    check(await scalar("select jsonb_array_length(public.m2_reference_catalog(1999)->'courses') v") === 0, "unknown year empty");
    check(await scalar("select jsonb_array_length(public.m2_reference_catalog()->'my_equivalences') v") === 0, "no student equivalence fabricated");
    await denied("insert into public.m2_curricula(program,year,revision,coverage,notes) values('Test',2026,'test','partial','')", "42501");
    await db.exec("reset role; set role anon");
    await denied("select * from public.m2_catalog_courses", "42501");
    await denied("select public.m2_reference_catalog(2026)", "42501");
    console.log(`${checks} SQL assertions PASS (isolated preflight)`);
  } finally { await db.close(); }
});

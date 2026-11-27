// User-run isolated test. No network, Cloud credentials, or production identities.
import { PGlite } from "npm:@electric-sql/pglite@0.5.15";

Deno.test("7 final: login resolver assignment, role and privilege boundaries", async () => {
  const db = await PGlite.create();
  let assertions = 0;
  const check = (ok: boolean, label: string) => {
    if (!ok) throw new Error(label);
    assertions++;
  };
  const scalar = async (sql: string, params: unknown[] = []) =>
    (await db.query<{ v: unknown }>(sql, params)).rows[0].v;
  const resolve = (id: string) => scalar("select private.m2_resolve_login($1) v", [id]);
  try {
    await db.exec(`
      create role anon; create role authenticated; create role service_role;
      create schema auth; create schema private;
      grant usage on schema private to anon,authenticated,service_role;
      create table auth.users(id int primary key,email text);
      create table public.profiles(id int primary key,role text,is_enabled boolean);
      create table public.students(user_id int,nim text unique);
      create table private.m2_staff_identities(user_id int unique,login_id text unique,email_delivery_enabled boolean);
      create table private.m2_staff(user_id int);
      create table private.m2_permission_advisors(advisor_id int,active boolean);
      create table private.m2_permission_instructors(instructor_id int,active boolean);
      create table private.m2_permission_monitors(user_id int,active boolean);
      insert into auth.users values (1,'student@example.invalid'),(2,'pa@example.invalid'),
        (3,'bap@example.invalid'),(4,'instructor@example.invalid'),(5,'unassigned@example.invalid');
      insert into public.profiles values(1,'student',true),(2,'lecturer',true),
        (3,'bap',true),(4,'lecturer',true),(5,'lecturer',true);
      insert into public.students values(1,'999000001');
      insert into private.m2_staff_identities values(2,'999000002',false),
        (3,'bap-demo-1',false),(4,'999000004',false),(5,'999000005',false);
      insert into private.m2_staff values(2),(3);
      insert into private.m2_permission_instructors values(4,true);
    `);
    const migration = await Deno.readTextFile(new URL(
      "../supabase/migrations/20261127132940_m2_permission_login_resolver.sql", import.meta.url));
    await db.exec(migration);
    // Applying the same function definition twice is safe and preserves mappings.
    await db.exec(migration);
    check(await resolve("999000001") === "student@example.invalid", "student mapping");
    check(await resolve("999000002") === "pa@example.invalid", "legacy PA mapping");
    check(await resolve("bap-demo-1") === "bap@example.invalid", "BAP alias mapping");
    check(await resolve("999000004") === "instructor@example.invalid", "permission-only instructor");
    check(await resolve("999000005") === null, "unassigned lecturer denied");
    check(await resolve("bap-demo-2") === null, "unknown alias denied");
    check(await resolve("112233") === null, "removed alias denied");
    await db.exec("update private.m2_permission_instructors set active=false where instructor_id=4");
    check(await resolve("999000004") === null, "inactive assignment denied");
    await db.exec("update private.m2_permission_instructors set active=true where instructor_id=4; update public.profiles set is_enabled=false where id=4");
    check(await resolve("999000004") === null, "disabled profile denied");
    await db.exec("update public.profiles set is_enabled=true,role='bap' where id=4");
    check(await resolve("999000004") === null, "instructor assignment cannot authorize wrong role");
    await db.exec("update public.profiles set role='lecturer' where id=4; update public.profiles set role='lecturer' where id=3");
    check(await resolve("bap-demo-1") === null, "BAP alias cannot become lecturer login");
    await db.exec("update public.profiles set role='bap' where id=3; update private.m2_staff_identities set email_delivery_enabled=true where user_id=3");
    check(await resolve("bap-demo-1") === null, "alias requires demo email guard");
    await db.exec("update private.m2_staff_identities set email_delivery_enabled=false where user_id=3; insert into public.students values(1,'bap-demo-1')");
    check(await resolve("bap-demo-1") === "bap@example.invalid", "student cannot shadow reserved alias");
    for (const role of ["anon", "authenticated"]) {
      await db.exec(`set role ${role}`);
      let denied = false;
      try { await resolve("999000004"); } catch (e) {
        denied = (e as { code?: string }).code === "42501";
      } finally { await db.exec("reset role"); }
      check(denied, `${role} cannot execute private resolver`);
    }
    await db.exec("set role service_role");
    check(await resolve("999000004") === "instructor@example.invalid", "gateway role can resolve");
    await db.exec("reset role");
    check(await scalar("select count(*)::int v from private.m2_staff where user_id=4") === 0,
      "resolver does not grant staff permissions");
    check(await scalar("select count(*)::int v from auth.users") === 5, "Auth users unchanged");
    console.log(`${assertions} resolver assertions PASS (in-memory only).`);
  } finally {
    await db.close();
  }
});

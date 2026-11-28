// F-04: pure in-memory PGlite. No Supabase Cloud or network queries.
// This tests the admin script's guards, atomic rollback, exact 7-class scope,
// login isolation, schedule labels and rerun idempotence.
import { PGlite } from 'npm:@electric-sql/pglite@0.5.15';

Deno.test('F-04 demo instructors: six explicit Auth accounts, scoped and atomic', async () => {
  const db = await PGlite.create();
  const q = async (sql: string) => (await db.query<{ v: unknown }>(sql)).rows[0].v;
  let assertions = 0;
  const check = (value: unknown, message: string) => {
    if (!value) throw new Error(`F-04: ${message}`);
    assertions++;
  };
  const uid = (n: number) => `10000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
  const manifest = [
    ['CSF101', 'Andika Prasetyo, S.Kom., M.Kom.', 'Dosen Simulasi 1', 3],
    ['CSF102', 'Bagas Setiawan, S.Kom., M.Kom.', 'Dosen Simulasi 2', 3],
    ['CSF103', 'Ratna Puspitasari, S.Si., M.Si.', 'Dosen Simulasi 3', 3],
    ['CSF104', 'Dimas Mahendra, S.Kom., M.Kom.', 'Dosen Simulasi 4', 3],
    ['MKU102', 'Samuel Pratama, S.Pd., M.Pd.', 'Dosen Simulasi 6', 2],
    ['MKU107', 'Putri Lestari, S.Pd., M.Pd.', 'Dosen Simulasi 10', 2],
    ['MKU111', 'Olivia Hartono, S.S., M.Hum.', 'Dosen Simulasi 11', 3],
  ] as const;
  const emails = [
    'dosen.csf102@example.com', 'dosen.csf103@example.com',
    'dosen.csf104@example.com', 'dosen.mku102@example.com',
    'dosen.mku107@example.com', 'dosen.mku111@example.com',
  ];
  const script = await Deno.readTextFile(new URL('f4_bind_demo_instructors.sql', import.meta.url));
  const runScript = async () => db.exec(script);
  const abortScript = async (reason: string) => {
    let error: unknown;
    try { await runScript(); } catch (e) { error = e; }
    check(Boolean(error), reason);
    if (error) await db.exec('rollback;');
  };

  try {
    await db.exec(`
      create schema auth;
      create schema private;
      create table auth.users(id uuid primary key, email text unique,
        email_confirmed_at timestamptz, deleted_at timestamptz, banned_until timestamptz);
      create table public.profiles(id uuid primary key references auth.users(id),
        full_name text not null,role text not null,is_enabled boolean not null);
      create table public.students(user_id uuid primary key references public.profiles(id),nim text unique);
      create table public.m2_courses(code text primary key,name text not null,credits int not null);
      create table public.m2_offerings(id text primary key,period_id text,course_code text references public.m2_courses(code),
        class_code text,track text,program text,lecturer text);
      create table public.m2_krs(user_id uuid, period_id text,status text,primary key(user_id,period_id));
      create table public.m2_krs_items(user_id uuid,period_id text,offering_id text references public.m2_offerings(id),
        primary key(user_id,period_id,offering_id));
      create table private.m2_staff(user_id uuid primary key);
      create table private.m2_permission_advisors(advisor_id uuid);
      create table private.m2_permission_monitors(user_id uuid);
      create table private.m2_staff_identities(user_id uuid primary key references public.profiles(id),
        login_id text unique not null check(login_id ~ '^[0-9]{6,20}$'),
        email_delivery_enabled bool not null default true);
      create table private.m2_permission_instructors(offering_id text primary key references public.m2_offerings(id),
        instructor_id uuid not null references public.profiles(id),active bool not null default true,
        assignment_basis text not null);
      create function private.instructor_role_guard() returns trigger language plpgsql as $$
      begin
        if not exists(select 1 from public.profiles where id=new.instructor_id
          and role='lecturer' and is_enabled) then
          raise exception 'Not an enabled lecturer';
        end if;
        return new;
      end $$;
      create trigger instructor_guard before insert or update on private.m2_permission_instructors
        for each row execute function private.instructor_role_guard();
    `);
    await db.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',
      [uid(1),'dante@example.com']);
    await db.query("insert into public.profiles(id,full_name,role,is_enabled) values($1,'Dante','student',true)",[uid(1)]);
    await db.query("insert into public.students(user_id,nim) values($1,'20240801001')",[uid(1)]);
    await db.query("insert into public.m2_krs(user_id,period_id,status) values($1,'2026-1','approved')",[uid(1)]);
    await db.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',
      [uid(2),'andika.prasetyo@example.com']);
    await db.query("insert into public.profiles(id,full_name,role,is_enabled) values($1,'Andika Prasetyo, S.Kom., M.Kom.','lecturer',true)",[uid(2)]);
    await db.query("insert into private.m2_staff_identities(user_id,login_id,email_delivery_enabled) values($1,'0314119001',false)",[uid(2)]);
    for (let idx=0; idx < manifest.length; idx++) {
      const [code,,label,credits] = manifest[idx];
      await db.query('insert into public.m2_courses(code,name,credits) values($1,$2,$3)', [code,`Fixture ${code}`,credits]);
      await db.query(`insert into public.m2_offerings(id,period_id,course_code,class_code,track,program,lecturer)
        values($1,'2026-1',$2,'DEMO-R','regular','Teknik Informatika',$3)`,
        [`2026-1-regular-${code}`,code,label]);
      await db.query("insert into public.m2_krs_items(user_id,period_id,offering_id) values($1,'2026-1',$2)",
        [uid(1),`2026-1-regular-${code}`]);
      if (idx>0 && idx<6) {
        await db.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',
          [uid(idx+2),emails[idx-1]]);
      }
    }
    await db.query(`insert into private.m2_permission_instructors(offering_id,instructor_id,assignment_basis)
      values('2026-1-regular-CSF101',$1,'Verified fixture')`,[uid(2)]);
    await abortScript('missing sixth demo Auth account must fail');
    check(await q('select count(*)::int v from private.m2_permission_instructors')===1,
      'first failed attempt must not add partial assignments');
    check(await q("select count(*)::int v from public.m2_offerings where lecturer like 'Dosen Simulasi %'")===7,
      'first failed attempt leaves all original schedule labels');
    check(await q("select count(*)::int v from public.profiles where role='lecturer'")===1,
      'first failed attempt must not add partial profiles');

    await db.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',
      [uid(8),emails[5]]);
    await runScript();
    check(await q('select count(*)::int v from private.m2_permission_instructors where active')===7,
      'seven active instructor mappings');
    check(await q("select count(*)::int v from private.m2_staff_identities where email_delivery_enabled=false")===7,
      'all instructor email recovery disabled');
    check(await q("select count(*)::int v from public.m2_offerings where lecturer like 'Dosen Simulasi %'")===0,
      'seven display names match authenticated accounts');
    check(await q("select count(*)::int v from private.m2_staff")===0,
      'no extra privileged staff');
    check(await q("select count(*)::int v from public.m2_krs_items")===7,
      'KRS seven courses preserved');
    check(await q("select sum(c.credits)::int v from public.m2_krs_items ki join public.m2_offerings o on o.id=ki.offering_id join public.m2_courses c on c.code=o.course_code")===19,
      'KRS 19 SKS preserved');
    check(await q('select count(distinct instructor_id)::int v from private.m2_permission_instructors')===7,
      'independent instructor identities');
    await runScript();
    check(await q('select count(*)::int v from private.m2_permission_instructors')===7,
      'rerunning must be idempotent');
    await db.exec("update public.profiles set role='bap' where id='10000000-0000-4000-8000-000000000003'");
    await abortScript('changing a lecturer to BAP blocks rerun');
    check(await q('select count(*)::int v from private.m2_permission_instructors')===7,
      'role mismatch rollback preserves assignments');
    console.log(`F-04 PGlite: ${assertions} assertions PASS (ephemeral fixtures, NO Cloud changes).`);
  } finally {
    await db.close();
  }
});

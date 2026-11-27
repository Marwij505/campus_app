-- Planning 6.1: attendance permission workflow, NOT semester academic leave.
-- Staged for manual SQL validation before Cloud deployment. No storage access yet.
create table private.m2_permission_advisors (
 student_id uuid not null references public.students(user_id),
 period_id text not null references public.m2_periods(id),
 advisor_id uuid not null references public.profiles(id),
 active boolean not null default true,
 assignment_basis text not null check(length(trim(assignment_basis)) between 3 and 500),
 primary key(student_id,period_id), check(student_id<>advisor_id)
);
create index m2_permission_advisors_actor on private.m2_permission_advisors(advisor_id);
create table private.m2_permission_instructors (
 offering_id text primary key references public.m2_offerings(id),
 instructor_id uuid not null references public.profiles(id),
 active boolean not null default true,
 assignment_basis text not null check(length(trim(assignment_basis)) between 3 and 500)
);
create index m2_permission_instructors_actor on private.m2_permission_instructors(instructor_id);
create table private.m2_permission_monitors (
 user_id uuid not null references public.profiles(id),
 program text not null, campus text not null,
 active boolean not null default true,
 assignment_basis text not null check(length(trim(assignment_basis)) between 3 and 500),
 primary key(user_id,program,campus)
);
create table public.m2_permission_requests (
 id uuid primary key default gen_random_uuid(),
 student_id uuid not null references public.students(user_id),
 request_key uuid not null,
 event_id text not null references public.m2_events(id),
 reason text not null check(length(trim(reason)) between 3 and 2000),
 status text not null default 'draft' check(status in ('draft','pending_pa','pending_instructor','approved','rejected_pa','rejected_instructor')),
 version integer not null default 1 check(version>0),
 advisor_id uuid references public.profiles(id),
 instructor_id uuid references public.profiles(id),
 academic_context jsonb not null check(jsonb_typeof(academic_context)='object'),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 submitted_at timestamptz,
 unique(student_id,request_key),
 check ((status='draft' and submitted_at is null and advisor_id is null and instructor_id is null)
   or (status<>'draft' and submitted_at is not null and advisor_id is not null and instructor_id is not null)),
 check(student_id is distinct from advisor_id and student_id is distinct from instructor_id)
);
-- One unresolved/approved permission for a student+meeting. Rejections permit a new request.
create unique index m2_permission_one_meeting on public.m2_permission_requests(student_id,event_id)
 where status in ('pending_pa','pending_instructor','approved');
create index m2_permission_requests_event on public.m2_permission_requests(event_id);
create index m2_permission_requests_advisor on public.m2_permission_requests(advisor_id,submitted_at);
create index m2_permission_requests_instructor on public.m2_permission_requests(instructor_id,submitted_at);
create table public.m2_permission_audit (
 request_id uuid not null references public.m2_permission_requests(id),
 version integer not null, actor_id uuid not null references public.profiles(id),
 actor_name text not null, actor_capacity text not null check(actor_capacity in ('student','advisor','instructor')),
 action text not null check(action in ('draft','submitted','approved','rejected')),
 resulting_status text not null, reason text not null,
 occurred_at timestamptz not null default now(),
 primary key(request_id,version)
);
create index m2_permission_audit_actor on public.m2_permission_audit(actor_id);
-- Separate table because m2_notifications requires a student registration FK.
create table public.m2_permission_notifications (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id),
 request_id uuid not null references public.m2_permission_requests(id),
 version integer not null, status text not null,
 created_at timestamptz not null default now(), read_at timestamptz,
 unique(user_id,request_id,version)
);
create index m2_permission_notifications_request on public.m2_permission_notifications(request_id);

create function private.m2_permission_assignment_guard() returns trigger
language plpgsql security invoker set search_path='' as $$
declare uid uuid; expected text; begin
 if tg_table_name='m2_permission_advisors' then uid:=new.advisor_id; expected:='lecturer';
 elsif tg_table_name='m2_permission_instructors' then uid:=new.instructor_id; expected:='lecturer';
 else uid:=new.user_id; expected:='bap'; end if;
 if not exists(select 1 from public.profiles where id=uid and role=expected and is_enabled) then
   raise exception 'Peran akun penugasan tidak sesuai' using errcode='23514';
 end if;
 return new;
end $$;
create trigger m2_permission_advisor_role before insert or update on private.m2_permission_advisors
 for each row execute function private.m2_permission_assignment_guard();
create trigger m2_permission_instructor_role before insert or update on private.m2_permission_instructors
 for each row execute function private.m2_permission_assignment_guard();
create trigger m2_permission_monitor_role before insert or update on private.m2_permission_monitors
 for each row execute function private.m2_permission_assignment_guard();

create function private.m2_permission_access(p_id uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select private.profile_session_valid() and exists(
   select 1 from public.m2_permission_requests r
   join public.m2_events e on e.id=r.event_id join public.m2_offerings o on o.id=e.offering_id
   join public.profiles actor on actor.id=auth.uid() and actor.is_enabled
   where r.id=p_id and (
     (actor.role='student' and r.student_id=actor.id)
     or (r.status<>'draft' and (
       (actor.role='lecturer' and r.advisor_id=actor.id and exists(select 1 from private.m2_permission_advisors a
         where a.student_id=r.student_id and a.period_id=o.period_id and a.advisor_id=actor.id and a.active))
       or (actor.role='lecturer' and r.instructor_id=actor.id and exists(select 1 from private.m2_permission_instructors i
         where i.offering_id=o.id and i.instructor_id=actor.id and i.active))
       or (actor.role='bap' and exists(select 1 from private.m2_permission_monitors b
         where b.user_id=actor.id and b.program=o.program and b.campus=o.campus and b.active))
     ))))
$$;

-- Resolve a meeting only from the caller's approved KRS. No free-form class/date.
create function private.m2_permission_context(p_event text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb; begin
 if not private.profile_session_valid() then raise exception 'Sesi tidak valid' using errcode='42501'; end if;
 select jsonb_build_object('event_id',e.id,'offering_id',o.id,'period_id',o.period_id,
   'course_code',c.code,'course_name',c.name,'class_code',o.class_code,'program',o.program,'campus',o.campus,
   'meeting',e.meeting,'starts_at',e.starts_at,'ends_at',e.ends_at,'schedule_revision',e.revision,
   'student_name',p.full_name,'student_nim',s.nim) into result
 from public.m2_krs k join public.m2_krs_items ki on ki.user_id=k.user_id and ki.period_id=k.period_id
 join public.m2_offerings o on o.id=ki.offering_id join public.m2_events e on e.offering_id=o.id
 join public.m2_courses c on c.code=o.course_code join public.profiles p on p.id=k.user_id
 join public.students s on s.user_id=p.id
 where k.user_id=auth.uid() and p.role='student' and p.is_enabled and k.status='approved'
   and o.period_id=k.period_id and e.id=p_event and e.kind='class' and e.meeting between 1 and 14 and not e.cancelled;
 if result is null then raise exception 'Pertemuan bukan bagian KRS sah atau telah dibatalkan' using errcode='42501'; end if;
 return result;
end $$;

create function private.m2_permission_record(p_id uuid,p_capacity text,p_action text,p_reason text) returns void
language plpgsql security definer set search_path='' as $$
declare r public.m2_permission_requests; begin
 select * into strict r from public.m2_permission_requests where id=p_id;
 insert into public.m2_permission_audit(request_id,version,actor_id,actor_name,actor_capacity,action,resulting_status,reason)
 select r.id,r.version,auth.uid(),p.full_name,p_capacity,p_action,r.status,p_reason from public.profiles p where p.id=auth.uid();
 if r.status<>'draft' then
   insert into public.m2_permission_notifications(user_id,request_id,version,status)
   select recipients.uid,r.id,r.version,r.status from (
     select r.student_id uid union select r.advisor_id union select r.instructor_id
     union select b.user_id from private.m2_permission_monitors b join public.profiles p on p.id=b.user_id
       where b.active and p.is_enabled and p.role='bap'
       and b.program=r.academic_context->>'program' and b.campus=r.academic_context->>'campus'
   ) recipients where recipients.uid is not null on conflict(user_id,request_id,version) do nothing;
 end if;
end $$;

-- Only this guarded entry point writes workflow state; every mutation is atomic.
create function private.m2_permission_command(p_action text,p_data jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare r public.m2_permission_requests; context jsonb; uid uuid:=auth.uid(); role_name text;
 advisor uuid; instructor uuid; note text:=btrim(p_data->>'reason'); capacity text; target text;
begin
 if not private.profile_session_valid() then raise exception 'Sesi tidak valid' using errcode='42501'; end if;
 select role into strict role_name from public.profiles where id=uid and is_enabled;
 if p_data is null or jsonb_typeof(p_data)<>'object' then raise exception 'Payload tidak valid' using errcode='22023'; end if;
 if coalesce(p_action,'') not in ('create','submit','decide_pa','decide_instructor','read_notification') then
   raise exception 'Tindakan tidak tersedia' using errcode='22023'; end if;
 if p_data ? 'attachments' then
   raise exception 'Lampiran belum didukung pada tahap backend ini' using errcode='22023'; end if;
 if p_action='create' then
   if role_name<>'student' then raise exception 'Hanya mahasiswa dapat mengajukan' using errcode='42501'; end if;
   if nullif(p_data->>'request_key','') is null or note is null or length(note) not between 3 and 2000 then
     raise exception 'Kunci pengajuan dan alasan wajib diisi' using errcode='22023'; end if;
   -- Serialize retries per student without locking or editing the student's KRS.
   perform pg_advisory_xact_lock(hashtextextended('m2-permission:'||uid::text,0));
   select * into r from public.m2_permission_requests where student_id=uid and request_key=(p_data->>'request_key')::uuid;
   if found then
     if r.event_id is distinct from p_data->>'event_id' or r.reason is distinct from note then
       raise exception 'Kunci pengajuan telah digunakan dengan isi berbeda' using errcode='22023'; end if;
     return to_jsonb(r);
   end if;
   context:=private.m2_permission_context(p_data->>'event_id');
   insert into public.m2_permission_requests(student_id,request_key,event_id,reason,academic_context)
   values(uid,(p_data->>'request_key')::uuid,p_data->>'event_id',note,context) returning * into r;
   perform private.m2_permission_record(r.id,'student','draft',note);
   return to_jsonb(r);
 end if;
 if p_action='read_notification' then
   update public.m2_permission_notifications set read_at=coalesce(read_at,now())
   where id=(p_data->>'id')::uuid and user_id=uid and private.m2_permission_access(request_id);
   if not found then raise exception 'Notifikasi tidak tersedia' using errcode='42501'; end if;
   return jsonb_build_object('read',true);
 end if;
 if p_action not in ('submit','decide_pa','decide_instructor') then
   raise exception 'Tindakan tidak tersedia' using errcode='22023'; end if;
 select * into r from public.m2_permission_requests where id=(p_data->>'id')::uuid for update;
 if not found or not private.m2_permission_access(r.id) then
   raise exception 'Pengajuan tidak tersedia' using errcode='42501'; end if;
 if (p_data->>'version')::integer is distinct from r.version then
   raise exception 'Pengajuan telah berubah; muat ulang' using errcode='PT409'; end if;
 if p_action='submit' then
   if role_name<>'student' or r.student_id<>uid or r.status<>'draft' then
     raise exception 'Pengajuan tidak dapat dikirim' using errcode='42501'; end if;
   -- A publication/KRS change cannot interleave the final eligibility check.
   perform 1 from public.m2_events e join public.m2_krs_items ki on ki.offering_id=e.offering_id
     join public.m2_krs k on k.user_id=ki.user_id and k.period_id=ki.period_id
     where e.id=r.event_id and k.user_id=uid for share of e,ki,k;
   context:=private.m2_permission_context(r.event_id);
   if context is distinct from r.academic_context then
     raise exception 'Jadwal atau identitas berubah; buat draf dari data terbaru' using errcode='PT409'; end if;
   -- Lock assignment rows so submission captures a single verified recipient set.
   select a.advisor_id into advisor from private.m2_permission_advisors a join public.profiles p on p.id=a.advisor_id
   where a.student_id=uid and a.period_id=context->>'period_id' and a.active and p.role='lecturer' and p.is_enabled for share of a;
   select i.instructor_id into instructor from private.m2_permission_instructors i join public.profiles p on p.id=i.instructor_id
   where i.offering_id=context->>'offering_id' and i.active and p.role='lecturer' and p.is_enabled for share of i;
   if advisor is null or instructor is null then
     raise exception 'PA atau akun dosen pengampu belum dipetakan' using errcode='22023'; end if;
   if not exists(select 1 from private.m2_permission_monitors b join public.profiles p on p.id=b.user_id
     where b.active and p.role='bap' and p.is_enabled and b.program=context->>'program' and b.campus=context->>'campus') then
     raise exception 'Petugas BAP belum dipetakan' using errcode='22023'; end if;
   update public.m2_permission_requests set status='pending_pa',version=version+1,advisor_id=advisor,
     instructor_id=instructor,submitted_at=now(),updated_at=now() where id=r.id returning * into r;
   perform private.m2_permission_record(r.id,'student','submitted',r.reason);
 else
   if role_name<>'lecturer' or note is null or length(note) not between 3 and 2000
     or coalesce(p_data->>'decision','') not in ('approve','reject') then
     raise exception 'Peran, keputusan atau alasan tidak valid' using errcode='42501'; end if;
   if p_action='decide_pa' then
     if r.status<>'pending_pa' or r.advisor_id<>uid then raise exception 'Bukan tahap atau PA pengajuan ini' using errcode='42501'; end if;
     perform 1 from private.m2_permission_advisors where student_id=r.student_id
       and period_id=r.academic_context->>'period_id' and advisor_id=uid and active for share;
     if not found then raise exception 'Penugasan PA telah berakhir' using errcode='42501'; end if;
     capacity:='advisor'; target:=case p_data->>'decision' when 'approve' then 'pending_instructor' else 'rejected_pa' end;
   else
     if r.status<>'pending_instructor' or r.instructor_id<>uid then raise exception 'Menunggu PA atau bukan dosen pengampu' using errcode='42501'; end if;
     perform 1 from private.m2_permission_instructors where offering_id=r.academic_context->>'offering_id'
       and instructor_id=uid and active for share;
     if not found then raise exception 'Penugasan pengampu telah berakhir' using errcode='42501'; end if;
     capacity:='instructor'; target:=case p_data->>'decision' when 'approve' then 'approved' else 'rejected_instructor' end;
   end if;
   update public.m2_permission_requests set status=target,version=version+1,updated_at=now() where id=r.id returning * into r;
   perform private.m2_permission_record(r.id,capacity,case p_data->>'decision' when 'approve' then 'approved' else 'rejected' end,note);
 end if;
 return to_jsonb(r);
end $$;

create function private.m2_permission_inbox() returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb; begin
 if not private.profile_session_valid() then raise exception 'Sesi tidak valid' using errcode='42501'; end if;
 select jsonb_build_object('server_now',now(),'attachments_supported',false,
 'requests',coalesce((select jsonb_agg(to_jsonb(r) order by r.updated_at desc,r.id) from public.m2_permission_requests r
   where private.m2_permission_access(r.id)),'[]'::jsonb),
 'audit',coalesce((select jsonb_agg(to_jsonb(a) order by a.occurred_at,a.version) from public.m2_permission_audit a
   where private.m2_permission_access(a.request_id)),'[]'::jsonb),
 'notifications',coalesce((select jsonb_agg(to_jsonb(n) order by n.created_at desc,n.id) from public.m2_permission_notifications n
   where n.user_id=auth.uid() and private.m2_permission_access(n.request_id)),'[]'::jsonb),
 'choices',coalesce((select jsonb_agg(jsonb_build_object('event_id',e.id,'offering_id',o.id,'period_id',o.period_id,
   'code',c.code,'name',c.name,'class_code',o.class_code,'meeting',e.meeting,'starts_at',e.starts_at,'ends_at',e.ends_at,
   'instructor_mapped',exists(select 1 from private.m2_permission_instructors i join public.profiles p on p.id=i.instructor_id
     where i.offering_id=o.id and i.active and p.role='lecturer' and p.is_enabled)) order by e.starts_at,e.id)
   from public.m2_krs k join public.m2_krs_items ki on ki.user_id=k.user_id and ki.period_id=k.period_id
   join public.m2_offerings o on o.id=ki.offering_id join public.m2_events e on e.offering_id=o.id
   join public.m2_courses c on c.code=o.course_code join public.profiles p on p.id=k.user_id
   where k.user_id=auth.uid() and p.role='student' and k.status='approved' and o.period_id=k.period_id
   and e.kind='class' and e.meeting between 1 and 14 and not e.cancelled),'[]'::jsonb)) into result;
 return result;
end $$;
create function public.m2_permission_inbox() returns jsonb language sql stable security invoker set search_path=''
 as $$ select private.m2_permission_inbox() $$;
create function public.m2_permission_command(p_action text,p_data jsonb) returns jsonb language sql security invoker set search_path=''
 as $$ select private.m2_permission_command(p_action,p_data) $$;

-- Deny direct client mutations, including audit and assignment spoofing.
do $$ declare t text; begin
 foreach t in array array['m2_permission_advisors','m2_permission_instructors','m2_permission_monitors'] loop
   execute format('alter table private.%I enable row level security',t);
   execute format('revoke all on private.%I from public,anon,authenticated',t);
 end loop;
 foreach t in array array['m2_permission_requests','m2_permission_audit','m2_permission_notifications'] loop
   execute format('alter table public.%I enable row level security',t);
   execute format('revoke all on public.%I from public,anon,authenticated',t);
   execute format('grant select on public.%I to authenticated',t);
 end loop;
end $$;
create policy permission_read on public.m2_permission_requests for select to authenticated using(private.m2_permission_access(id));
create policy permission_read on public.m2_permission_audit for select to authenticated using(private.m2_permission_access(request_id));
create policy permission_read on public.m2_permission_notifications for select to authenticated
 using(user_id=(select auth.uid()) and private.m2_permission_access(request_id));
revoke all on function private.m2_permission_assignment_guard(),private.m2_permission_access(uuid),
 private.m2_permission_context(text),private.m2_permission_record(uuid,text,text,text),
 private.m2_permission_command(text,jsonb),private.m2_permission_inbox(),
 public.m2_permission_command(text,jsonb),public.m2_permission_inbox() from public,anon,authenticated;
grant execute on function private.m2_permission_access(uuid),private.m2_permission_command(text,jsonb),private.m2_permission_inbox(),
 public.m2_permission_command(text,jsonb),public.m2_permission_inbox() to authenticated;

-- Permit-only staff need their login identity without receiving finance/academic
-- command privileges. The existing session check and identity payload stay intact.
create or replace function private.m2_staff_identity() returns jsonb
language plpgsql security definer set search_path='' as $$
begin
 if not private.profile_session_valid() then raise exception 'Sesi tidak valid' using errcode='42501'; end if;
 return (select jsonb_build_object('user_id',i.user_id,'login_id',i.login_id)
 from private.m2_staff_identities i join public.profiles p on p.id=i.user_id
 where i.user_id=auth.uid() and p.role in ('lecturer','bap') and p.is_enabled and (
   exists(select 1 from private.m2_staff s where s.user_id=i.user_id)
   or (p.role='lecturer' and (exists(select 1 from private.m2_permission_advisors a where a.advisor_id=i.user_id and a.active)
     or exists(select 1 from private.m2_permission_instructors a where a.instructor_id=i.user_id and a.active)))
   or (p.role='bap' and exists(select 1 from private.m2_permission_monitors b where b.user_id=i.user_id and b.active))));
end $$;
revoke all on function private.m2_staff_identity() from public,anon;
grant execute on function private.m2_staff_identity() to authenticated;

-- Explicit user-authorized PA/BAP assignments, resolved by existing identities.
-- No Auth creation, instructor fabrication, academic changes, or role replacement.
do $$ declare student uuid; advisor uuid; monitor uuid; begin
 select s.user_id into student from public.students s join public.profiles p on p.id=s.user_id
 where s.nim='20240801001' and p.role='student' and p.is_enabled;
 select i.user_id into advisor from private.m2_staff_identities i join public.profiles p on p.id=i.user_id
 where i.login_id='0221028503' and p.full_name='Herman' and p.role='lecturer' and p.is_enabled;
 select i.user_id into monitor from private.m2_staff_identities i join public.profiles p on p.id=i.user_id
 where i.login_id='112233' and p.full_name='Yanto' and p.role='bap' and p.is_enabled;
 if student is not null and (advisor is null or monitor is null) then
   raise exception 'Identitas PA/BAP belum cocok; penugasan tidak diterapkan';
 end if;
 if student is not null and advisor is not null and monitor is not null then
   insert into private.m2_permission_advisors(student_id,period_id,advisor_id,assignment_basis)
   select student,r.period_id,advisor,'Instruksi pemilik proyek 26 November 2026: Herman PA Dante'
   from public.m2_registrations r where r.user_id=student and r.period_id='2026-1';
   insert into private.m2_permission_monitors(user_id,program,campus,assignment_basis)
   select monitor,r.program,r.campus,'Instruksi pemilik proyek 26 November 2026: Yanto pemantau BAP'
   from public.m2_registrations r where r.user_id=student and r.period_id='2026-1';
 end if;
end $$;

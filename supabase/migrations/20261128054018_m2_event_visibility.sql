-- SRS F-01. No row mutations, fixture clock changes, or new staff permissions.
-- Deploy together with the chatbot RPC caller, after owner-run negative tests.
-- Base-table RLS cannot redact columns: remove client SELECT entirely. Existing
-- academic staff keep their guarded m2_review / publish_event RPCs; permission
-- participants keep the assignment-scoped inbox. Neither gains global access.
revoke select on public.m2_events from public, anon, authenticated;
revoke select (id,offering_id,kind,meeting,starts_at,ends_at,room,mode,plan,
  realization,realized_at,cancelled,change_reason,revision,published_at)
  on public.m2_events from public, anon, authenticated;

-- Defense in depth if a later change reintroduces non-sensitive column access.
-- This policy alone is NOT a substitute for the revoked table/column grants.
alter policy event_read on public.m2_events to authenticated using (
  (select private.profile_session_valid()) and published_at<=now() and exists (
    select 1 from public.m2_krs_items i join public.m2_krs k using(user_id,period_id)
    where i.user_id=(select auth.uid()) and i.offering_id=m2_events.offering_id
      and k.status='approved'
  )
);

-- Narrow definer required to project the now-inaccessible base table. Authenticated
-- callers can only read their OWN approved KRS; no student-id or time override.
-- Public entry remains INVOKER. Explicit fields prevent future columns leaking.
create function private.m2_schedule(p_period text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare u uuid:=auth.uid(); r public.m2_registrations; t timestamptz;
begin
 if not private.profile_session_valid() or not exists (
   select 1 from public.profiles where id=u and is_enabled and role='student'
 ) then raise exception 'Sesi mahasiswa diperlukan' using errcode='42501'; end if;
 select * into r from public.m2_registrations where user_id=u and period_id=p_period;
 if not found then return '[]'::jsonb; end if;
 -- Same clock as m2_student_snapshot. Operational records use server time;
 -- fixture time is only set by administrators in isolated tests.
 t:=private.m2_now(r);
 return (select coalesce(jsonb_agg(jsonb_build_object(
   'id',e.id,'offering_id',e.offering_id,'kind',e.kind,'meeting',e.meeting,
   'starts_at',e.starts_at,'ends_at',e.ends_at,'room',e.room,'mode',e.mode,'plan',e.plan,
   'realization',case when e.realized_at<=t then e.realization end,
   'realized_at',case when e.realized_at<=t then e.realized_at end,
   'cancelled',e.cancelled,'change_reason',e.change_reason,'revision',e.revision,
   'published_at',e.published_at,'course_code',o.course_code,'class_code',o.class_code,
   'lecturer',o.lecturer,'title',c.name) order by e.starts_at,e.id),'[]'::jsonb)
   from public.m2_events e join public.m2_offerings o on o.id=e.offering_id
   join public.m2_courses c on c.code=o.course_code
   join public.m2_krs_items i on i.offering_id=o.id
   join public.m2_krs k on k.user_id=i.user_id and k.period_id=i.period_id
   where i.user_id=u and i.period_id=p_period and o.period_id=p_period
     and k.status='approved' and e.published_at<=t);
end $$;
create function public.m2_schedule(p_period text) returns jsonb
language sql stable security invoker set search_path='' as $$
 select private.m2_schedule(p_period)
$$;
revoke all on function private.m2_schedule(text),public.m2_schedule(text) from public,anon,authenticated;
grant execute on function private.m2_schedule(text),public.m2_schedule(text) to authenticated;

-- Same existing ownership/eligibility contract, now also requiring publication.
-- Rechecked by create AND submit; knowing an unpublished event ID is insufficient.
create or replace function private.m2_permission_context(p_event text) returns jsonb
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
   and o.period_id=k.period_id and e.id=p_event and e.kind='class' and e.meeting between 1 and 14
   and not e.cancelled and e.published_at<=now();
 if result is null then raise exception 'Pertemuan tidak tersedia: belum dipublikasikan, bukan KRS sah, atau telah dibatalkan' using errcode='42501'; end if;
 return result;
end $$;

create or replace function private.m2_permission_inbox() returns jsonb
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
   where k.user_id=auth.uid() and p.role='student' and p.is_enabled and k.status='approved' and o.period_id=k.period_id
   and e.kind='class' and e.meeting between 1 and 14 and not e.cancelled and e.published_at<=now()),'[]'::jsonb)) into result;
 return result;
end $$;
-- Existing ACLs on replaced functions and the public evidence wrapper are retained.
-- No change to m2_review, m2_command, notifications, stored permission history,
-- assignments, attachment policies, calendar serializer or academic/financial data.

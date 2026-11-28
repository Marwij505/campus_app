-- F-05: Student-owned read-only M2 context for the deterministic SIAKAD chat.
-- Apply using a NEW `npx supabase migration new f5_chat_profile_context`
-- migration AFTER validating local Flutter tests; DO NOT execute this SQL
-- directly until the Cloud baseline and permissions have been reviewed.
-- Does not update M1 `students`, M2 registrations, KRS, or assignments.

create or replace function private.m2_chat_profile_context()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $f5$
declare
  v_owner uuid := auth.uid();
  v_result jsonb;
begin
  if v_owner is null
     or not private.profile_session_valid()
     or not exists (
       select 1 from public.profiles p
       where p.id = v_owner and p.role = 'student' and p.is_enabled
     ) then
    raise exception 'Sesi mahasiswa tidak valid'
      using errcode = '42501';
  end if;

  select jsonb_build_object(
    'period_id', r.period_id,
    'period_label', t.label,
    'semester', r.semester,
    'entry_year', r.entry_year,
    'campus', r.campus,
    'advisor_name', a_profile.full_name,
    'advisor_assigned', a_profile.id is not null
  ) into v_result
  from public.m2_registrations r
  join public.m2_periods t on t.id = r.period_id
  left join private.m2_permission_advisors a
    on a.student_id = r.user_id
   and a.period_id = r.period_id
   and a.active
  left join public.profiles a_profile
    on a_profile.id = a.advisor_id
   and a_profile.role = 'lecturer'
   and a_profile.is_enabled
  where r.user_id = v_owner
  order by
    case
      when now() >= t.starts_at and now() < t.ends_at then 0
      when now() >= t.registration_opens and now() < t.starts_at then 1
      when now() < t.starts_at then 2
      else 3
    end,
    t.starts_at desc
  limit 1;

  -- NULL explicitly means no accessible M2 registration. Never guess by NIM.
  return v_result;
end;
$f5$;

revoke all on function private.m2_chat_profile_context() from public, anon, authenticated;
grant execute on function private.m2_chat_profile_context() to authenticated;

-- Public-facing invoker wrapper. The privileged implementation remains
-- in the unexposed private schema with the ownership/session checks above.
create or replace function public.m2_chat_profile_context()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $f5$
  select private.m2_chat_profile_context();
$f5$;

revoke all on function public.m2_chat_profile_context() from public, anon, authenticated;
grant execute on function public.m2_chat_profile_context() to authenticated;

-- D26-M1 STAGE 2: A03/A04/A06/A09/A11. Berlaku SETELAH stage 1.
-- Forward-only: jangan edit migrasi applied, tidak backfill, tidak mengubah data November.
-- Fungsi internal menormalisasi validity semua pembacaan. Waktu dari server.
create or replace function private.d26_m1_attendance_validity(p_session uuid,p_student uuid)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_s private.d26_m1_attendance_sessions; v_r private.d26_m1_attendance_records;
        v_e public.m2_events; v_perm public.m2_permission_requests; v_reason text;
begin
  select * into v_s from private.d26_m1_attendance_sessions where id=p_session;
  select * into v_r from private.d26_m1_attendance_records where session_id=p_session and student_id=p_student;
  if v_s.id is null or v_r.student_id is null or v_s.state<>'final' then
    return jsonb_build_object('effective',false,'needs_review',false,'invalid',true,'reason','not_final');
  end if;
  select * into v_e from public.m2_events where id=v_s.event_id;
  if v_e.id is null or v_e.cancelled or v_e.published_at is null or v_e.kind<>'class' then
    return jsonb_build_object('effective',false,'needs_review',false,'invalid',true,'reason','cancelled_or_unpublished');
  end if;
  if v_r.status is null or v_e.ends_at>now() then
    return jsonb_build_object('effective',false,'needs_review',true,'invalid',false,'reason','incomplete_or_future');
  end if;
  if v_e.revision<>v_s.event_revision then
    return jsonb_build_object('effective',false,'needs_review',true,'invalid',false,'reason','event_revision');
  end if;
  if v_r.status='I' then
    select * into v_perm from public.m2_permission_requests where id=v_r.permission_request_id;
    if v_perm.id is null or v_perm.student_id<>v_r.student_id or v_perm.event_id<>v_s.event_id
       or v_perm.status<>'approved' or v_perm.version is distinct from v_r.permission_version then
      return jsonb_build_object('effective',false,'needs_review',true,'invalid',false,'reason','permission_changed');
    end if;
  end if;
  if v_r.status='A' and exists(select 1 from public.m2_permission_requests pr
       where pr.student_id=v_r.student_id and pr.event_id=v_s.event_id and pr.status='approved'
         and (pr.id is distinct from v_r.reviewed_permission_id
           or pr.version is distinct from v_r.reviewed_permission_version)) then
    return jsonb_build_object('effective',false,'needs_review',true,'invalid',false,'reason','late_permission');
  end if;
  return jsonb_build_object('effective',true,'needs_review',false,'invalid',false,'reason','effective');
end $$;
revoke all on function private.d26_m1_attendance_validity(uuid,uuid) from public,anon,authenticated;

-- Pilihan scope pengguna; batas 1-50 dan cursor terikat sesi & snapshot.
-- Target monitor diturunkan HANYA dari kelas assigned dan KRS approved, bukan roster global.
create or replace function private.d26_m1_attendance_capabilities_impl(p_period text,p_cursor jsonb,p_limit integer)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_role text; v_full jsonb:='[]'::jsonb; v_data jsonb:='[]'::jsonb;
        v_total int; v_snapshot text; v_last text; v_app text:=auth.jwt()->>'session_id'; v_next jsonb;
begin
  v_role:=private.d26_m1_attendance_actor();
  if p_period is null or p_limit is null or p_limit not between 1 and 50 then
    raise exception 'Parameter capabilities tidak sah' using errcode='22023'; end if;
  with scope as (
    select 'offering:'||o.id k, jsonb_build_object('kind','offering','offering_id',o.id,
      'course_code',o.course_code,'class_code',o.class_code,'capacity','student') obj
      from public.m2_krs k join public.m2_krs_items ki using(user_id,period_id)
      join public.m2_offerings o on o.id=ki.offering_id
      where v_role='student' and k.user_id=auth.uid() and k.period_id=p_period and k.status='approved'
    union all
    select 'offering:'||o.id,jsonb_build_object('kind','offering','offering_id',o.id,
      'course_code',o.course_code,'class_code',o.class_code,'capacity','instructor')
      from private.m2_permission_instructors i join public.m2_offerings o on o.id=i.offering_id
      where v_role='lecturer' and i.instructor_id=auth.uid() and i.active and o.period_id=p_period
    union all
    select 'advisee:'||a.student_id::text,jsonb_build_object('kind','advisee','student_id',a.student_id,
      'nim',st.nim,'name',p.full_name,'capacity','advisor')
      from private.m2_permission_advisors a join public.students st on st.user_id=a.student_id
      join public.profiles p on p.id=a.student_id
      where v_role='lecturer' and a.advisor_id=auth.uid() and a.active and a.period_id=p_period
    union all
    select 'monitor:'||o.id||':'||k.user_id::text,
      jsonb_build_object('kind','monitor_target','offering_id',o.id,'course_code',o.course_code,
        'class_code',o.class_code,'student_id',k.user_id,'nim',st.nim,
        'name',p.full_name,'capacity','monitor')
      from private.m2_permission_monitors m join public.m2_offerings o
        on o.program=m.program and o.campus=m.campus
      join public.m2_krs_items ki on ki.offering_id=o.id
      join public.m2_krs k on k.user_id=ki.user_id and k.period_id=ki.period_id
      join public.students st on st.user_id=k.user_id
      join public.profiles p on p.id=k.user_id
      where v_role='bap' and m.user_id=auth.uid() and m.active and o.period_id=p_period
        and k.status='approved'
    union all
    select 'monitor:'||o.id||':'||r.student_id::text,
      jsonb_build_object('kind','monitor_target','offering_id',o.id,'course_code',o.course_code,
        'class_code',o.class_code,'student_id',r.student_id,'nim',st.nim,
        'name',p.full_name,'capacity','monitor')
      from private.m2_permission_monitors m join public.m2_offerings o
        on o.program=m.program and o.campus=m.campus
      join private.d26_m1_attendance_sessions s on s.offering_id=o.id
      join private.d26_m1_attendance_records r on r.session_id=s.id
      join public.students st on st.user_id=r.student_id
      join public.profiles p on p.id=r.student_id
      where v_role='bap' and m.user_id=auth.uid() and m.active
        and o.period_id=p_period and s.state='final'
  ) select coalesce(jsonb_agg(obj||jsonb_build_object('key',k) order by k),'[]'::jsonb)
      into v_full from (select distinct on (k) k,obj from scope order by k) d;
  v_snapshot:=md5(v_full::text);
  if p_cursor is not null then
    if jsonb_typeof(p_cursor)<>'object' or p_cursor->>'actor' is distinct from auth.uid()::text
       or p_cursor->>'app_session' is distinct from v_app
       or p_cursor->>'period' is distinct from p_period or p_cursor->>'role' is distinct from v_role
       or p_cursor->>'snapshot' is distinct from v_snapshot then
      raise exception 'Capabilities cursor/snapshot berubah' using errcode='PT409'; end if;
    v_last:=p_cursor->>'last_key';
    if v_last is null then raise exception 'Cursor tanpa key' using errcode='22023'; end if;
  end if;
  with page as (select value from jsonb_array_elements(v_full) value
    where v_last is null or value->>'key'>v_last order by value->>'key' limit p_limit+1)
    select count(*),coalesce(jsonb_agg(value order by value->>'key') filter(where ord<=p_limit),'[]'::jsonb)
      into v_total,v_data from (select value,row_number() over(order by value->>'key') ord from page) x;
  if v_total>p_limit then
    v_next:=jsonb_build_object('actor',auth.uid(),'app_session',v_app,'period',p_period,
      'role',v_role,'snapshot',v_snapshot,'last_key',v_data->(p_limit-1)->>'key');
  end if;
  return jsonb_build_object('contract_version',1,'simulation',true,'server_now',now(),
    'period_id',p_period,'role',v_role,'items',v_data,'next_cursor',v_next);
end $$;

-- Baca final/roster/worklist: semua mode berbagi proyeksi validity dan cursor snapshot.
create or replace function private.d26_m1_attendance_read_impl(
  p_mode text,p_period text,p_filters jsonb,p_cursor jsonb,p_limit integer)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_role text; v_capacity text; v_student uuid; v_offering text; v_sid uuid;
        v_full jsonb:='[]'::jsonb; v_data jsonb; v_page jsonb:='[]'::jsonb;
        v_next jsonb; v_snapshot text; v_app text:=auth.jwt()->>'session_id';
        v_last text; v_direction text:='desc'; v_total int;
        v_s private.d26_m1_attendance_sessions; v_h int; v_i int; v_sick int; v_a int;
        v_final int; v_review int; v_invalid int; v_elapsed int; v_done int;
begin
  v_role:=private.d26_m1_attendance_actor();
  if p_period is null or p_filters is null or jsonb_typeof(p_filters)<>'object'
     or p_limit is null or p_limit not between 1 and 50 then
    raise exception 'Parameter pembacaan tidak sah' using errcode='22023'; end if;
  if exists(select 1 from jsonb_object_keys(p_filters) k
    where k not in ('offering_id','student_id','session_id','status','review')) then
    raise exception 'Filter tidak dikenal' using errcode='22023'; end if;
  if p_mode in ('own_summary','own_history','own_detail') then
    if v_role<>'student' or p_filters ? 'student_id' then
      raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='student';v_student:=auth.uid();
  elsif p_mode in ('instructor_worklist','instructor_roster') then
    if v_role<>'lecturer' then raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='instructor';
    if p_filters ? 'student_id' then raise exception 'Filter akun tidak diizinkan' using errcode='42501'; end if;
  elsif p_mode in ('advisor_summary','advisor_detail') then
    if v_role<>'lecturer' then raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='advisor';
  elsif p_mode in ('monitor_summary','monitor_detail') then
    if v_role<>'bap' then raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='monitor';
  else raise exception 'Mode tidak didukung' using errcode='22023'; end if;
  if p_filters ? 'student_id' then v_student:=(p_filters->>'student_id')::uuid; end if;
  if p_filters ? 'session_id' then v_sid:=(p_filters->>'session_id')::uuid; end if;
  v_offering:=p_filters->>'offering_id';
  if v_capacity in ('advisor','monitor') then
    if v_student is null or (v_capacity='monitor' and v_offering is null) then
      raise exception 'Pilih mahasiswa/kelas dalam penugasan' using errcode='22023'; end if;
    if v_capacity='advisor' and not exists (select 1 from private.m2_permission_advisors a
      where a.advisor_id=auth.uid() and a.student_id=v_student and a.period_id=p_period and a.active) then
      raise exception 'Mahasiswa bukan bimbingan' using errcode='42501'; end if;
    if v_capacity='monitor' and (not private.d26_m1_attendance_can_read(v_student,v_offering,p_period,'monitor')
       or not exists(select 1 from public.m2_krs k join public.m2_krs_items ki
             on ki.user_id=k.user_id and ki.period_id=k.period_id
             where k.user_id=v_student and k.period_id=p_period and k.status='approved'
               and ki.offering_id=v_offering
          union all select 1 from private.d26_m1_attendance_records r
             join private.d26_m1_attendance_sessions s on s.id=r.session_id
             where r.student_id=v_student and s.period_id=p_period and s.offering_id=v_offering)) then
      raise exception 'Target monitoring tidak ditugaskan' using errcode='42501'; end if;
  end if;
  if v_sid is not null and v_capacity in ('student','advisor','monitor') and not exists(
    select 1 from private.d26_m1_attendance_sessions s where s.id=v_sid
     and s.period_id=p_period and (v_offering is null or s.offering_id=v_offering)
     and exists(select 1 from private.d26_m1_attendance_records r
       where r.session_id=s.id and r.student_id=v_student)
     and private.d26_m1_attendance_can_read(v_student,s.offering_id,p_period,v_capacity)) then
    raise exception 'Detail tidak dalam scope' using errcode='42501'; end if;
  if p_mode='instructor_roster' then
    select * into v_s from private.d26_m1_attendance_sessions s where s.id=v_sid and s.period_id=p_period;
    if v_s.id is null or not private.d26_m1_attendance_instructor(v_s.offering_id) then
      raise exception 'Akses roster ditolak' using errcode='42501'; end if;
    select coalesce(jsonb_agg(jsonb_build_object('key',r.student_id::text,
      'student_id',r.student_id,'nim',st.nim,'name',p.full_name,'status',r.status,
      'sickness_note',r.sickness_note,'permission_request_id',r.permission_request_id,
      'reviewed_permission_id',r.reviewed_permission_id,'reviewed_permission_version',r.reviewed_permission_version,
      'approved_permission_id',pr.id,'approved_permission_version',pr.version)
      order by r.student_id),'[]'::jsonb) into v_full
      from private.d26_m1_attendance_records r
      join public.students st on st.user_id=r.student_id join public.profiles p on p.id=r.student_id
      left join lateral(select x.id,x.version from public.m2_permission_requests x
        where x.student_id=r.student_id and x.event_id=v_s.event_id and x.status='approved'
        order by x.updated_at desc limit 1) pr on true
      where r.session_id=v_s.id;
    v_direction:='asc';
  elsif p_mode='instructor_worklist' then
    select coalesce(jsonb_agg(obj order by obj->>'key'),'[]'::jsonb) into v_full from (
      select jsonb_build_object('key',to_char(e.starts_at at time zone 'UTC','YYYYMMDDHH24MISSUS')||':'||e.id,
      'event_id',e.id,'offering_id',o.id,'course_code',o.course_code,'class_code',o.class_code,
      'meeting',e.meeting,'starts_at',e.starts_at,'ends_at',e.ends_at,'event_revision',e.revision,
      'state',s.state,'session_id',s.id,'version',s.version,
      'needs_review',s.id is not null and s.event_revision<>e.revision,
      'recorded_count',(select count(*) from private.d26_m1_attendance_records r
          where r.session_id=s.id and r.status is not null),
      'roster_count',coalesce(s.roster_count,0)) obj
      from private.m2_permission_instructors i join public.m2_offerings o on o.id=i.offering_id
      join public.m2_events e on e.offering_id=o.id
      left join private.d26_m1_attendance_sessions s on s.event_id=e.id
      where i.instructor_id=auth.uid() and i.active and o.period_id=p_period
        and e.kind='class' and not e.cancelled and e.published_at is not null and e.starts_at<=now()
        and (v_offering is null or o.id=v_offering)
        and (p_filters->>'status' is null or coalesce(s.state,'new')=p_filters->>'status')
    ) x;
    v_direction:='asc';
  elsif p_mode in ('own_summary','advisor_summary','monitor_summary') then
    if v_student is null then raise exception 'Mahasiswa wajib dipilih' using errcode='22023'; end if;
    with finals as (
      select r.status,private.d26_m1_attendance_validity(s.id,r.student_id) valid,s.id
      from private.d26_m1_attendance_records r
      join private.d26_m1_attendance_sessions s on s.id=r.session_id
      where r.student_id=v_student and s.period_id=p_period and s.state='final'
        and (v_offering is null or s.offering_id=v_offering)
        and private.d26_m1_attendance_can_read(v_student,s.offering_id,p_period,v_capacity)
    ) select count(*) filter(where valid->>'effective'='true' and status='H'),
        count(*) filter(where valid->>'effective'='true' and status='I'),
        count(*) filter(where valid->>'effective'='true' and status='S'),
        count(*) filter(where valid->>'effective'='true' and status='A'),
        count(*) filter(where valid->>'effective'='true'),
        count(*) filter(where valid->>'needs_review'='true'),
        count(*) filter(where valid->>'invalid'='true')
       into v_h,v_i,v_sick,v_a,v_final,v_review,v_invalid from finals;
    -- Union id event KRS approved saat ini + snapshot final efektif historis.
    with eligible as (
      select e.id event_id from public.m2_krs k join public.m2_krs_items ki using(user_id,period_id)
      join public.m2_events e on e.offering_id=ki.offering_id
      where k.user_id=v_student and k.period_id=p_period and k.status='approved'
        and e.kind='class' and not e.cancelled and e.published_at is not null and e.ends_at<=now()
        and (v_offering is null or e.offering_id=v_offering)
        and private.d26_m1_attendance_can_read(v_student,e.offering_id,p_period,v_capacity)
      union
      select s.event_id from private.d26_m1_attendance_sessions s
      join private.d26_m1_attendance_records r on r.session_id=s.id and r.student_id=v_student
      where s.period_id=p_period and s.state='final'
        and (v_offering is null or s.offering_id=v_offering)
        and coalesce((s.event_snapshot->>'ends_at')::timestamptz,now())<=now()
        and private.d26_m1_attendance_can_read(v_student,s.offering_id,p_period,v_capacity)
        and private.d26_m1_attendance_validity(s.id,v_student)->>'effective'='true'
    ) select count(*) into v_elapsed from eligible;
    v_data:=jsonb_build_object('student_id',v_student,'H',v_h,'I',v_i,'S',v_sick,'A',v_a,
      'effective_final_count',v_final,
      'attendance_percent',case when v_final>0 then round(v_h*100.0/v_final,2) else null end,
      'scheduled_elapsed_count',v_elapsed,
      'coverage_percent',case when v_elapsed>0 then round(v_final*100.0/v_elapsed,2) else null end,
      'not_final_count',greatest(0,v_elapsed-v_final),
      'needs_review_count',v_review,'cancelled_ineligible_count',v_invalid,
      'historical_eligibility_unknown',true,
      'coverage_explanation','Sesi final efektif / union pertemuan berlalu yang memenuhi scope',
      'session_targets',coalesce((select jsonb_agg(t.item order by t.started desc) from (
        select s.id sid,(s.event_snapshot->>'starts_at')::timestamptz started,
           jsonb_build_object('session_id',s.id,'offering_id',s.offering_id,
             'meeting',s.event_snapshot->>'meeting',
             'course_code',s.event_snapshot->>'course_code',
             'class_code',s.event_snapshot->>'class_code') item
          from private.d26_m1_attendance_records r
          join private.d26_m1_attendance_sessions s on s.id=r.session_id
          where r.student_id=v_student and s.state='final' and s.period_id=p_period
            and (v_offering is null or s.offering_id=v_offering)
            and private.d26_m1_attendance_can_read(v_student,s.offering_id,p_period,v_capacity)
          order by (s.event_snapshot->>'starts_at')::timestamptz desc limit p_limit
      ) t),'[]'::jsonb));
    return jsonb_build_object('contract_version',1,'simulation',true,'server_now',now(),
      'period_id',p_period,'capacity',v_capacity,'data',v_data,'next_cursor',null);
  else
    if p_mode in ('own_detail','advisor_detail','monitor_detail') and v_sid is null then
      raise exception 'Session wajib dipilih' using errcode='22023'; end if;
    select coalesce(jsonb_agg(obj order by obj->>'key' desc),'[]'::jsonb) into v_full from (
      select jsonb_build_object('key',to_char((s.event_snapshot->>'starts_at')::timestamptz at time zone 'UTC',
        'YYYYMMDDHH24MISSUS')||':'||s.event_id,
        'session_id',s.id,'event_id',s.event_id,'offering_id',s.offering_id,
        'course_code',s.event_snapshot->>'course_code','class_code',s.event_snapshot->>'class_code',
        'meeting',s.event_snapshot->>'meeting','starts_at',s.event_snapshot->>'starts_at',
        'ends_at',s.event_snapshot->>'ends_at','status',r.status,
        'effective',val.obj->>'effective'='true','needs_review',val.obj->>'needs_review'='true',
        'invalid',val.obj->>'invalid'='true','validity_reason',val.obj->>'reason',
        'state',s.state,'finalized_at',s.finalized_at,'updated_at',r.updated_at) obj
      from private.d26_m1_attendance_records r
      join private.d26_m1_attendance_sessions s on s.id=r.session_id
      cross join lateral (select private.d26_m1_attendance_validity(s.id,r.student_id) as obj) val
      where r.student_id=v_student and s.period_id=p_period and s.state='final'
        and (v_sid is null or s.id=v_sid) and (v_offering is null or s.offering_id=v_offering)
        and private.d26_m1_attendance_can_read(v_student,s.offering_id,p_period,v_capacity)
        and (p_filters->>'status' is null or r.status=p_filters->>'status')
        and (p_filters->>'review' is null or (val.obj->>'needs_review')::boolean=(p_filters->>'review')::boolean)
    ) x;
  end if;
  -- Pencocokan snapshot semua halaman, mencegah skip/duplicate saat data berubah.
  v_snapshot:=md5(coalesce(v_full,'[]'::jsonb)::text||coalesce(v_s.version::text,''));
  if p_cursor is not null then
    if jsonb_typeof(p_cursor)<>'object' or p_cursor->>'actor' is distinct from auth.uid()::text
      or p_cursor->>'app_session' is distinct from v_app
      or p_cursor->>'period' is distinct from p_period or p_cursor->>'mode' is distinct from p_mode
      or p_cursor->>'filters_hash' is distinct from md5(p_filters::text)
      or p_cursor->>'snapshot' is distinct from v_snapshot then
      raise exception 'Cursor/snapshot berubah; muat ulang' using errcode='PT409'; end if;
    v_last:=p_cursor->>'last_key';
    if v_last is null then raise exception 'Cursor tidak lengkap' using errcode='22023'; end if;
  end if;
  with page as (select value from jsonb_array_elements(coalesce(v_full,'[]'::jsonb)) value
      where v_last is null or (v_direction='asc' and value->>'key'>v_last)
         or (v_direction='desc' and value->>'key'<v_last)
      order by case when v_direction='asc' then value->>'key' end asc,
               case when v_direction='desc' then value->>'key' end desc limit p_limit+1),
  numbered as (select value,row_number() over(order by
        case when v_direction='asc' then value->>'key' end asc,
        case when v_direction='desc' then value->>'key' end desc) ord from page)
  select count(*),coalesce(jsonb_agg(value order by ord) filter(where ord<=p_limit),'[]'::jsonb)
    into v_total,v_page from numbered;
  if v_total>p_limit then
    v_next:=jsonb_build_object('actor',auth.uid(),'app_session',v_app,'period',p_period,
      'mode',p_mode,'filters_hash',md5(p_filters::text),'snapshot',v_snapshot,
      'last_key',v_page->(p_limit-1)->>'key');
  end if;
  if p_mode='instructor_roster' then
    -- Preview diff tidak mengubah roster. Konten lengkap butuh pagination.
    select jsonb_build_object('session_id',s.id,'event_id',s.event_id,'version',s.version,
      'state',s.state,'event_revision',s.event_revision,'event_snapshot',s.event_snapshot,
      'snapshot_roster_digest',s.roster_digest,
      'current_roster_digest',md5(private.d26_m1_attendance_roster(s.period_id,s.offering_id)::text),
      'current_event_revision',(select e.revision from public.m2_events e where e.id=s.event_id),
      'added_students',coalesce((select jsonb_agg((x->>'student_id')::uuid)
         from jsonb_array_elements(private.d26_m1_attendance_roster(s.period_id,s.offering_id)) x
         where not exists(select 1 from private.d26_m1_attendance_records r
           where r.session_id=s.id and r.student_id=(x->>'student_id')::uuid)),'[]'::jsonb),
      'removed_students',coalesce((select jsonb_agg(r.student_id) from private.d26_m1_attendance_records r
         where r.session_id=s.id and not exists(select 1 from jsonb_array_elements(
          private.d26_m1_attendance_roster(s.period_id,s.offering_id)) x
          where (x->>'student_id')::uuid=r.student_id)),'[]'::jsonb),
      'records',v_page) into v_data from private.d26_m1_attendance_sessions s where s.id=v_sid;
  else v_data:=v_page;
  end if;
  return jsonb_build_object('contract_version',1,'simulation',true,'server_now',now(),
    'period_id',p_period,'capacity',v_capacity,'data',v_data,'next_cursor',v_next,
    'snapshot_version',v_snapshot);
end $$;

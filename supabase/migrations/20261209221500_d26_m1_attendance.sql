-- D26 M1: presensi akademik DEMO; migration additive, tidak menyentuh data November.
-- REVIEW DAN DRY RUN dahulu: dijalankan pengguna, bukan otomatis oleh ZIP ini.
-- Semua tabel mentah private. Hanya fungsi public terotentikasi yang menjadi API.

create table private.d26_m1_attendance_sessions (
  id uuid primary key default gen_random_uuid(),
  event_id text not null unique references public.m2_events(id),
  offering_id text not null references public.m2_offerings(id),
  period_id text not null references public.m2_periods(id),
  event_revision integer not null,
  event_snapshot jsonb not null default '{}'::jsonb,
  roster_count integer not null check (roster_count > 0),
  roster_digest text not null,
  state text not null default 'draft' check (state in ('draft','final')),
  version integer not null default 1 check (version > 0),
  simulation boolean not null default true check (simulation),
  held_confirmation boolean not null default false,
  created_by uuid not null references public.profiles(id),
  updated_by uuid not null references public.profiles(id),
  finalized_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((state='draft' and finalized_at is null) or
         (state='final' and finalized_at is not null and held_confirmation))
);
create index d26_attendance_period_offering on private.d26_m1_attendance_sessions(period_id,offering_id);

create table private.d26_m1_attendance_records (
  session_id uuid not null references private.d26_m1_attendance_sessions(id),
  student_id uuid not null references public.students(user_id),
  period_id text not null references public.m2_periods(id),
  offering_id text not null references public.m2_offerings(id),
  krs_version integer not null,
  status text check (status in ('H','I','S','A')),
  permission_request_id uuid references public.m2_permission_requests(id),
  permission_version integer,
  sickness_note text,
  reviewed_permission_id uuid references public.m2_permission_requests(id),
  reviewed_permission_version integer,
  review_reason text,
  updated_by uuid references public.profiles(id),
  updated_at timestamptz,
  primary key (session_id, student_id),
  check ((status='I') = (permission_request_id is not null)),
  check (status='S' or sickness_note is null),
  check (sickness_note is null or char_length(btrim(sickness_note)) between 3 and 500)
);
create index d26_attendance_own on private.d26_m1_attendance_records(student_id,session_id);

-- Append-only audit also acts as the per-actor request-key replay receipt.
create table private.d26_m1_attendance_audit (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references private.d26_m1_attendance_sessions(id),
  actor_id uuid not null references public.profiles(id),
  app_session_id uuid not null,
  capacity text not null check (capacity='instructor'),
  action text not null,
  reason text,
  previous_version integer not null,
  resulting_version integer not null,
  request_key uuid not null,
  payload_hash text not null,
  receipt jsonb not null,
  safe_delta jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now(),
  unique (actor_id,request_key), unique (session_id,resulting_version)
);
create index d26_attendance_audit_session on private.d26_m1_attendance_audit(session_id,occurred_at desc);

alter table private.d26_m1_attendance_sessions enable row level security;
alter table private.d26_m1_attendance_records enable row level security;
alter table private.d26_m1_attendance_audit enable row level security;
revoke all on private.d26_m1_attendance_sessions, private.d26_m1_attendance_records, private.d26_m1_attendance_audit from public, anon, authenticated;

-- Semua pemeriksaan hak berada di database, tidak dari UI atau parameter actor.
create function private.d26_m1_attendance_actor() returns text
language plpgsql stable security definer set search_path='' as $$
declare v_role text;
begin
  if auth.uid() is null or not private.profile_session_valid() then
    raise exception 'Sesi tidak berlaku' using errcode='42501';
  end if;
  select p.role into v_role from public.profiles p where p.id=auth.uid() and p.is_enabled;
  if v_role is null then raise exception 'Akun tidak diizinkan' using errcode='42501'; end if;
  return v_role;
end $$;

create function private.d26_m1_attendance_instructor(p_offering text) returns boolean
language sql stable security definer set search_path='' as $$
  select exists (
    select 1 from private.m2_permission_instructors i
    join public.profiles p on p.id=i.instructor_id
    where i.offering_id=p_offering and i.instructor_id=auth.uid() and i.active
      and p.role='lecturer' and p.is_enabled and private.profile_session_valid()
  );
$$;

create function private.d26_m1_attendance_roster(p_period text,p_offering text) returns jsonb
language sql stable security definer set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'student_id', k.user_id, 'krs_version', k.version) order by k.user_id), '[]'::jsonb)
  from public.m2_krs k join public.m2_krs_items ki
    on ki.user_id=k.user_id and ki.period_id=k.period_id
  where k.period_id=p_period and ki.offering_id=p_offering and k.status='approved';
$$;

-- Only explicit capabilities; count/group data is filtered by assignment first.
create function private.d26_m1_attendance_capabilities_impl(p_period text,p_cursor jsonb,p_limit integer)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_role text; v_data jsonb; v_now timestamptz:=now();
begin
  v_role:=private.d26_m1_attendance_actor();
  if p_period is null or p_limit not between 1 and 50 or p_cursor is not null then
    raise exception 'Parameter periode, batas atau cursor tidak sah' using errcode='22023';
  end if;
  if v_role='student' then
    select coalesce(jsonb_agg(jsonb_build_object(
      'offering_id',o.id,'course_code',o.course_code,'class_code',o.class_code,
      'period_id',o.period_id,'capacity','student') order by o.id),'[]'::jsonb) into v_data
    from public.m2_krs k join public.m2_krs_items ki using(user_id,period_id)
    join public.m2_offerings o on o.id=ki.offering_id
    where k.user_id=auth.uid() and k.period_id=p_period and k.status='approved';
  elsif v_role='lecturer' then
    select coalesce(jsonb_agg(jsonb_build_object(
      'offering_id',o.id,'course_code',o.course_code,'class_code',o.class_code,
      'period_id',o.period_id,'capacity','instructor') order by o.id),'[]'::jsonb) into v_data
    from private.m2_permission_instructors i join public.m2_offerings o on o.id=i.offering_id
    where i.instructor_id=auth.uid() and i.active and o.period_id=p_period;
  else
    v_data:='[]'::jsonb;
  end if;
  return jsonb_build_object('contract_version',1,'simulation',true,'server_now',v_now,
    'period_id',p_period,'role',v_role,'items',v_data,'next_cursor',null);
end $$;

-- Shared guard for own/advisor/BAP/lecturer read, always rechecked server-side.
create function private.d26_m1_attendance_can_read(p_student uuid,p_offering text,p_period text,p_capacity text)
returns boolean language plpgsql stable security definer set search_path='' as $$
declare v_role text;
begin
  v_role:=private.d26_m1_attendance_actor();
  if p_capacity='student' then return v_role='student' and p_student=auth.uid(); end if;
  if p_capacity='instructor' then return v_role='lecturer' and private.d26_m1_attendance_instructor(p_offering); end if;
  if p_capacity='advisor' then
    return v_role='lecturer' and exists(select 1 from private.m2_permission_advisors a
      where a.student_id=p_student and a.period_id=p_period and a.advisor_id=auth.uid() and a.active);
  end if;
  if p_capacity='monitor' then
    return v_role='bap' and exists(select 1 from private.m2_permission_monitors m
      join public.m2_offerings o on o.program=m.program and o.campus=m.campus
      where o.id=p_offering and m.user_id=auth.uid() and m.active);
  end if;
  return false;
end $$;

-- Semua proyeksi final bersifat read-only, tidak memanggil m2_snapshot/m2_command.
create function private.d26_m1_attendance_read_impl(
  p_mode text,p_period text,p_filters jsonb,p_cursor jsonb,p_limit integer)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_role text; v_capacity text; v_data jsonb; v_event text; v_id uuid;
        v_offering text; v_student uuid; v_count int; v_h int; v_i int; v_s int; v_a int;
        v_final int; v_elapsed int; v_review int; v_items jsonb; v_next jsonb;
begin
  v_role:=private.d26_m1_attendance_actor();
  if p_period is null or p_limit not between 1 and 50
     or p_filters is null or jsonb_typeof(p_filters)<>'object' then
    raise exception 'Parameter pembacaan tidak sah' using errcode='22023';
  end if;
  -- Cursor hanya menentukan halaman; hak akses SELALU diperiksa ulang.
  if p_cursor is not null and (
      jsonb_typeof(p_cursor)<>'object' or p_cursor->>'actor' is distinct from auth.uid()::text
      or p_cursor->>'period' is distinct from p_period
      or p_cursor->>'mode' is distinct from p_mode
      or p_cursor->>'filters_hash' is distinct from md5(p_filters::text)
  ) then raise exception 'Cursor tidak sesuai sesi/filter' using errcode='PT409'; end if;
  if p_mode in ('own_summary','own_history','own_detail') then
    if v_role<>'student' then raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='student'; v_student:=auth.uid();
  elsif p_mode in ('instructor_worklist','instructor_roster') then
    if v_role<>'lecturer' then raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='instructor';
  elsif p_mode in ('advisor_summary','advisor_detail') then
    if v_role<>'lecturer' then raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='advisor';
  elsif p_mode in ('monitor_summary','monitor_detail') then
    if v_role<>'bap' then raise exception 'Akses ditolak' using errcode='42501'; end if;
    v_capacity:='monitor';
  else raise exception 'Mode tidak didukung' using errcode='22023'; end if;

  if p_filters ? 'student_id' and v_capacity not in ('advisor','monitor') then
    raise exception 'Filter akun tidak diizinkan' using errcode='42501'; end if;
  if p_filters ? 'student_id' then v_student:=(p_filters->>'student_id')::uuid; end if;
  if p_filters ? 'session_id' then v_id:=(p_filters->>'session_id')::uuid; end if;
  v_offering:=p_filters->>'offering_id';
  if v_capacity in ('instructor','advisor','monitor') and v_offering is null and v_id is null and v_student is null then
    -- Tanpa filter global, tidak mengembalikan roster semua mahasiswa.
    if v_capacity <> 'instructor' then
      raise exception 'Pilih kelas atau mahasiswa yang ditugaskan' using errcode='22023';
    end if;
  end if;

  if p_mode='instructor_worklist' then
    select coalesce(jsonb_agg(x.obj order by x.starts_at,x.event_id),'[]'::jsonb) into v_data from (
      select e.starts_at,e.id event_id,jsonb_build_object('event_id',e.id,'offering_id',o.id,
       'period_id',o.period_id,'course_code',o.course_code,'class_code',o.class_code,
       'meeting',e.meeting,'starts_at',e.starts_at,'ends_at',e.ends_at,
       'event_revision',e.revision,'state',s.state,'session_id',s.id,'version',s.version,
       'needs_review',s.id is not null and s.event_revision<>e.revision) obj
      from private.m2_permission_instructors i join public.m2_offerings o on o.id=i.offering_id
      join public.m2_events e on e.offering_id=o.id
      left join private.d26_m1_attendance_sessions s on s.event_id=e.id
      where i.instructor_id=auth.uid() and i.active and o.period_id=p_period
        and e.kind='class' and not e.cancelled and e.published_at is not null
        and (v_offering is null or o.id=v_offering)
        and (p_cursor is null or (e.starts_at,e.id) >
          ((p_cursor->>'last_start')::timestamptz,p_cursor->>'last_id'))
      order by e.starts_at,e.id limit p_limit
    ) x;
    if jsonb_array_length(v_data)=p_limit then
      v_next:=jsonb_build_object('actor',auth.uid(),'period',p_period,'mode',p_mode,
        'filters_hash',md5(p_filters::text),'last_start',v_data->(p_limit-1)->>'starts_at',
        'last_id',v_data->(p_limit-1)->>'event_id');
    end if;
  elsif p_mode='instructor_roster' then
    select s.offering_id into v_offering from private.d26_m1_attendance_sessions s
      where s.id=v_id and s.period_id=p_period;
    if v_offering is null or not private.d26_m1_attendance_instructor(v_offering) then
      raise exception 'Akses ditolak' using errcode='42501'; end if;
    select jsonb_build_object('session_id',s.id,'event_id',s.event_id,'version',s.version,
       'state',s.state,'event_snapshot',s.event_snapshot,'snapshot_roster_digest',s.roster_digest,
       'current_event_revision',(select revision from public.m2_events where id=s.event_id),
       'current_roster_digest',md5(private.d26_m1_attendance_roster(s.period_id,s.offering_id)::text),
       'records',coalesce((select jsonb_agg(jsonb_build_object(
         'student_id',r.student_id,'nim',st.nim,'name',p.full_name,'status',r.status,
         'sickness_note',r.sickness_note,'permission_request_id',r.permission_request_id,
         'approved_permission_id',pr.id) order by st.nim)
         from private.d26_m1_attendance_records r
         join public.students st on st.user_id=r.student_id join public.profiles p on p.id=r.student_id
         left join lateral (select x.id from public.m2_permission_requests x
           where x.student_id=r.student_id and x.event_id=s.event_id and x.status='approved'
           order by x.updated_at desc limit 1) pr on true
         where r.session_id=s.id),'[]'::jsonb)) into v_data
    from private.d26_m1_attendance_sessions s where s.id=v_id;
  elsif p_mode in ('own_summary','advisor_summary','monitor_summary') then
    -- Per-account own summary. Advisors/monitors must explicitly supply an in-scope student.
    if v_student is null then raise exception 'Mahasiswa wajib dipilih' using errcode='22023'; end if;
    select count(*) filter(where r.status='H'),count(*) filter(where r.status='I'),
      count(*) filter(where r.status='S'),count(*) filter(where r.status='A'),
      count(distinct s.id),count(*) filter(where s.event_revision<>e.revision)
      into v_h,v_i,v_s,v_a,v_final,v_review
      from private.d26_m1_attendance_records r
      join private.d26_m1_attendance_sessions s on s.id=r.session_id
      join public.m2_events e on e.id=s.event_id
      where r.student_id=v_student and s.period_id=p_period and s.state='final'
        and e.kind='class' and not e.cancelled and e.published_at is not null
        and s.event_revision=e.revision
        and not (r.status='A' and exists (
          select 1 from public.m2_permission_requests pr
          where pr.student_id=r.student_id and pr.event_id=s.event_id
            and pr.status='approved' and
            (r.reviewed_permission_id is distinct from pr.id or
             r.reviewed_permission_version is distinct from pr.version)))
        and (v_offering is null or v_offering=s.offering_id)
        and private.d26_m1_attendance_can_read(v_student,s.offering_id,p_period,v_capacity);
    select count(distinct e.id) into v_elapsed
      from public.m2_krs k join public.m2_krs_items ki using(user_id,period_id)
      join public.m2_events e on e.offering_id=ki.offering_id
      where k.user_id=v_student and k.period_id=p_period and k.status='approved'
        and e.kind='class' and not e.cancelled and e.published_at is not null and e.ends_at<=now()
        and (v_offering is null or v_offering=e.offering_id)
        and private.d26_m1_attendance_can_read(v_student,e.offering_id,p_period,v_capacity);
    select count(*) into v_review from private.d26_m1_attendance_records r
      join private.d26_m1_attendance_sessions s on s.id=r.session_id
      join public.m2_events e on e.id=s.event_id
      where r.student_id=v_student and s.period_id=p_period and s.state='final'
        and (v_offering is null or s.offering_id=v_offering)
        and private.d26_m1_attendance_can_read(v_student,s.offering_id,p_period,v_capacity)
        and (s.event_revision<>e.revision or exists (
          select 1 from public.m2_permission_requests pr
          where pr.student_id=r.student_id and pr.event_id=s.event_id
            and pr.status='approved' and r.status='A' and
            (r.reviewed_permission_id is distinct from pr.id or
             r.reviewed_permission_version is distinct from pr.version)));
    v_count:=v_h+v_i+v_s+v_a;
    v_data:=jsonb_build_object('student_id',v_student,'H',v_h,'I',v_i,'S',v_s,'A',v_a,
      'effective_final_count',v_count,
      'attendance_percent',case when v_count>0 then round(100.0*v_h/v_count,2) else null end,
      'scheduled_elapsed_count',v_elapsed,
      'coverage_percent',case when v_elapsed>0 then round(100.0*v_final/v_elapsed,2) else null end,
      'not_final_count',greatest(0,v_elapsed-v_final),'needs_review_count',v_review,
      'historical_eligibility_unknown',true);
  else
    -- Final detail/history, scoped by enrollment or explicit assignment. No cross-user leak.
    if p_mode in ('own_detail','advisor_detail','monitor_detail') and v_id is null then
      raise exception 'Session wajib dipilih' using errcode='22023'; end if;
    select coalesce(jsonb_agg(x.obj order by x.starts_at desc,x.event_id desc),'[]'::jsonb) into v_data from (
      select e.starts_at,e.id event_id,jsonb_build_object(
        'session_id',s.id,'event_id',s.event_id,'offering_id',s.offering_id,
        'course_code',o.course_code,'class_code',o.class_code,'meeting',e.meeting,
        'starts_at',s.event_snapshot->>'starts_at',
        'status',r.status,'needs_review',s.event_revision<>e.revision,
        'state',s.state,'finalized_at',s.finalized_at) obj
      from private.d26_m1_attendance_records r
      join private.d26_m1_attendance_sessions s on s.id=r.session_id
      join public.m2_events e on e.id=s.event_id
      join public.m2_offerings o on o.id=s.offering_id
      where s.period_id=p_period and s.state='final' and r.student_id=v_student
        and (v_id is null or s.id=v_id) and (v_offering is null or s.offering_id=v_offering)
        and private.d26_m1_attendance_can_read(r.student_id,s.offering_id,p_period,v_capacity)
        and (p_cursor is null or (e.starts_at,e.id) <
          ((p_cursor->>'last_start')::timestamptz,p_cursor->>'last_id'))
      order by e.starts_at desc,e.id desc limit p_limit
    ) x;
    if jsonb_array_length(v_data)=p_limit then
      v_next:=jsonb_build_object('actor',auth.uid(),'period',p_period,'mode',p_mode,
        'filters_hash',md5(p_filters::text),'last_start',v_data->(p_limit-1)->>'starts_at',
        'last_id',v_data->(p_limit-1)->>'event_id');
    end if;
  end if;
  return jsonb_build_object('contract_version',1,'simulation',true,'server_now',now(),
    'period_id',p_period,'capacity',v_capacity,'data',coalesce(v_data,'[]'::jsonb),
    'next_cursor',v_next);
end $$;

-- Mutasi atomik: tetap satu transaksi PostgreSQL, bukan multi-request dari Flutter.
create function private.d26_m1_attendance_command_impl(p_action text,p_data jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_actor uuid:=auth.uid(); v_app uuid; v_event public.m2_events; v_s private.d26_m1_attendance_sessions;
        v_offering public.m2_offerings; v_request uuid; v_previous private.d26_m1_attendance_audit;
        v_hash text; v_receipt jsonb; v_roster jsonb; v_digest text; v_entry jsonb;
        v_student uuid; v_status text; v_permission uuid; v_sickness text;
        v_reason text:=btrim(coalesce(p_data->>'reason','')); v_expected int; v_count int;
        v_new int; v_changed int:=0; v_perm_record public.m2_permission_requests;
begin
  if private.d26_m1_attendance_actor()<>'lecturer' then raise exception 'Khusus pengampu' using errcode='42501'; end if;
  if p_data is null or jsonb_typeof(p_data)<>'object' or
     p_action not in ('create_draft','save_batch','refresh_draft','finalize','correct') then
    raise exception 'Perintah tidak sah' using errcode='22023'; end if;
  if p_data->>'capacity' is distinct from 'instructor' then raise exception 'Capacity tidak sah' using errcode='42501'; end if;
  v_request:=(p_data->>'request_key')::uuid;
  v_expected:=(p_data->>'expected_version')::integer;
  v_app:=nullif(auth.jwt()->>'session_id','')::uuid;
  if v_request is null or v_expected is null or v_app is null then
    raise exception 'Version/session/request key wajib' using errcode='22023'; end if;
  -- jsonb menyajikan urutan kunci kanonis; caller tidak memilih actor atau waktu.
  v_hash:=md5(jsonb_build_object('action',p_action,'data',p_data)::text);
  perform pg_advisory_xact_lock(hashtextextended(v_actor::text||':'||v_request::text,0));
  select * into v_previous from private.d26_m1_attendance_audit
   where actor_id=v_actor and request_key=v_request;
  if found then
    if v_previous.payload_hash<>v_hash or v_previous.app_session_id<>v_app
       or not private.d26_m1_attendance_instructor(
          (select offering_id from private.d26_m1_attendance_sessions where id=v_previous.session_id)) then
      raise exception 'Konflik request key atau akses dicabut' using errcode='PT409'; end if;
    return jsonb_set(v_previous.receipt,'{replayed}','true'::jsonb);
  end if;

  if p_action in ('create_draft','save_batch','refresh_draft','finalize') then
    -- SHARE locks melindungi roster dari writer KRS lama selama transaksi pendek.
    perform set_config('lock_timeout','3000ms',true);
    lock table public.m2_krs, public.m2_krs_items in share mode;
  end if;

  if p_action='create_draft' then
    if v_expected<>0 then raise exception 'Version awal wajib 0' using errcode='22023'; end if;
    select * into v_event from public.m2_events where id=p_data->>'event_id' for update;
    if not found then raise exception 'Event tidak ditemukan' using errcode='42501'; end if;
    select * into v_offering from public.m2_offerings where id=v_event.offering_id for share;
    if v_event.kind<>'class' or v_event.cancelled or v_event.published_at is null
       or v_event.starts_at>now() or
       (p_data->>'expected_event_revision')::integer is distinct from v_event.revision
       or not private.d26_m1_attendance_instructor(v_event.offering_id) then
      raise exception 'Event tidak tersedia untuk pengampu' using errcode='42501'; end if;
    perform pg_advisory_xact_lock(hashtextextended('d26-event:'||v_event.id,0));
    if exists(select 1 from private.d26_m1_attendance_sessions where event_id=v_event.id) then
      raise exception 'Draf event sudah ada; muat ulang' using errcode='PT409'; end if;
    v_roster:=private.d26_m1_attendance_roster(v_offering.period_id,v_offering.id);
    v_count:=jsonb_array_length(v_roster);
    if v_count=0 then raise exception 'Roster sah kosong' using errcode='22023'; end if;
    v_digest:=md5(v_roster::text);
    insert into private.d26_m1_attendance_sessions(event_id,offering_id,period_id,event_revision,
      event_snapshot,roster_count,roster_digest,created_by,updated_by)
    values (v_event.id,v_offering.id,v_offering.period_id,v_event.revision,
      jsonb_build_object('event_id',v_event.id,'meeting',v_event.meeting,'starts_at',v_event.starts_at,
        'ends_at',v_event.ends_at,'room',v_event.room,'mode',v_event.mode,
        'course_code',v_offering.course_code,'class_code',v_offering.class_code),
      v_count,v_digest,v_actor,v_actor) returning * into v_s;
    insert into private.d26_m1_attendance_records(session_id,student_id,period_id,offering_id,krs_version)
      select v_s.id,(x->>'student_id')::uuid,v_s.period_id,v_s.offering_id,(x->>'krs_version')::int
      from jsonb_array_elements(v_roster) as x;
  else
    select * into v_s from private.d26_m1_attendance_sessions
      where id=(p_data->>'session_id')::uuid for update;
    if not found or not private.d26_m1_attendance_instructor(v_s.offering_id) then
      raise exception 'Sesi tidak tersedia untuk pengampu' using errcode='42501'; end if;
    select * into v_event from public.m2_events where id=v_s.event_id for share;
    if v_s.version<>v_expected or v_event.revision is distinct from
         (p_data->>'expected_event_revision')::int then
      raise exception 'Version atau revisi telah berubah' using errcode='PT409'; end if;
    if v_event.kind<>'class' or v_event.cancelled or v_event.published_at is null
       or v_event.offering_id<>v_s.offering_id then
      raise exception 'Event bukan kelas aktif' using errcode='PT409'; end if;
    if v_s.state='final' and p_action<>'correct' then
      raise exception 'Presensi sudah final' using errcode='PT409'; end if;
    if v_s.state='draft' and p_action='correct' then
      raise exception 'Koreksi hanya untuk final' using errcode='PT409'; end if;
    if p_action in ('finalize','correct') and now()<v_event.ends_at then
      raise exception 'Kelas belum selesai' using errcode='22023'; end if;
    if v_s.event_revision<>v_event.revision and p_action not in ('refresh_draft','correct') then
      raise exception 'Revisi jadwal berubah; muat ulang presensi' using errcode='PT409';
    end if;
    if p_action='correct' and v_s.event_revision<>v_event.revision
       and p_data->>'confirm_event_review' is distinct from 'true' then
      raise exception 'Konfirmasi tinjauan jadwal baru diperlukan' using errcode='PT409';
    end if;
    if p_action<>'correct' then
      v_roster:=private.d26_m1_attendance_roster(v_s.period_id,v_s.offering_id);
      v_digest:=md5(v_roster::text);
      if jsonb_array_length(v_roster)=0 then raise exception 'Roster kosong' using errcode='PT409'; end if;
    end if;

    if p_action='refresh_draft' then
      if p_data->>'expected_roster_digest' is distinct from v_digest
          or p_data->>'confirm_reconcile' is distinct from 'true' then
        raise exception 'Preview roster berubah atau belum disetujui' using errcode='PT409'; end if;
      delete from private.d26_m1_attendance_records r where r.session_id=v_s.id and not exists(
        select 1 from jsonb_array_elements(v_roster) x where (x->>'student_id')::uuid=r.student_id);
      insert into private.d26_m1_attendance_records(session_id,student_id,period_id,offering_id,krs_version)
       select v_s.id,(x->>'student_id')::uuid,v_s.period_id,v_s.offering_id,(x->>'krs_version')::int
       from jsonb_array_elements(v_roster) x on conflict(session_id,student_id) do nothing;
      update private.d26_m1_attendance_sessions set roster_count=jsonb_array_length(v_roster),
        roster_digest=v_digest,event_revision=v_event.revision,
        event_snapshot=jsonb_build_object('event_id',v_event.id,'meeting',v_event.meeting,
          'starts_at',v_event.starts_at,'ends_at',v_event.ends_at,'room',v_event.room,
          'mode',v_event.mode,'course_code',v_s.event_snapshot->>'course_code',
          'class_code',v_s.event_snapshot->>'class_code')
        where id=v_s.id;
      v_changed:=1;
    elsif p_action in ('save_batch','correct') then
      if jsonb_typeof(p_data->'entries')<>'array' or jsonb_array_length(p_data->'entries') not between 1 and 50 then
        raise exception 'Batch wajib 1 sampai 50' using errcode='22023'; end if;
      if p_action='save_batch' and v_s.roster_digest<>v_digest then
        raise exception 'Roster berubah; preview dan refresh' using errcode='PT409'; end if;
      if p_action='correct' and char_length(v_reason) not between 3 and 500 then
        raise exception 'Alasan koreksi 3 sampai 500 karakter' using errcode='22023'; end if;
      if (select count(distinct x->>'student_id') from jsonb_array_elements(p_data->'entries') x)
          <> jsonb_array_length(p_data->'entries') then
        raise exception 'Mahasiswa duplikat dalam batch' using errcode='22023'; end if;
      for v_entry in select value from jsonb_array_elements(p_data->'entries') loop
        v_student:=(v_entry->>'student_id')::uuid;
        v_status:=v_entry->>'status'; v_sickness:=nullif(btrim(coalesce(v_entry->>'sickness_note','')),'');
        v_permission:=nullif(v_entry->>'permission_request_id','')::uuid;
        if v_status is not null and v_status not in ('H','I','S','A') then
          raise exception 'Status presensi tidak dikenal' using errcode='22023'; end if;
        if v_status='S' and (v_sickness is null or char_length(v_sickness) not between 3 and 500) then
          raise exception 'Catatan sakit wajib 3 sampai 500 karakter' using errcode='22023'; end if;
        if v_status is distinct from 'I' and v_permission is not null then
          raise exception 'Referensi izin hanya untuk status I' using errcode='22023'; end if;
        if v_status='I' then
          select * into v_perm_record from public.m2_permission_requests pr
             where pr.id=v_permission and pr.student_id=v_student and pr.event_id=v_s.event_id
               and pr.status='approved' for share;
          if not found then raise exception 'Izin approved untuk event tidak ditemukan' using errcode='22023'; end if;
        end if;
        -- Persetujuan izin tidak otomatis menjadi Hadir/Izin.
        -- Jika tetap Alpa saat izin approved, dosen harus acknowledge secara eksplisit.
        if v_status='A' and exists (
          select 1 from public.m2_permission_requests pr where pr.student_id=v_student
            and pr.event_id=v_s.event_id and pr.status='approved'
        ) and (v_entry->>'reviewed_permission_id' is null
          or char_length(btrim(coalesce(v_entry->>'review_reason',''))) not between 3 and 500) then
          raise exception 'Izin approved harus ditinjau sebelum tetap Alpa' using errcode='PT409';
        end if;
        if not exists(select 1 from private.d26_m1_attendance_records r
          where r.session_id=v_s.id and r.student_id=v_student) then
          raise exception 'Mahasiswa bukan roster snapshot' using errcode='42501'; end if;
        if v_status='A' and v_entry->>'reviewed_permission_id' is not null then
          if not exists (select 1 from public.m2_permission_requests pr
            where pr.id=(v_entry->>'reviewed_permission_id')::uuid
              and pr.student_id=v_student and pr.event_id=v_s.event_id
              and pr.status='approved'
              and pr.version=(v_entry->>'reviewed_permission_version')::int) then
            raise exception 'Review izin tidak sesuai' using errcode='PT409'; end if;
        end if;
        if p_action='correct' and not exists (
          select 1 from private.d26_m1_attendance_records r
           where r.session_id=v_s.id and r.student_id=v_student
             and (r.status is distinct from v_status or
                  r.permission_request_id is distinct from v_permission or
                  r.sickness_note is distinct from (case when v_status='S' then v_sickness else null end))
        ) then raise exception 'Koreksi tanpa perubahan' using errcode='22023'; end if;
        update private.d26_m1_attendance_records r set status=v_status,
          permission_request_id=v_permission,
          permission_version=case when v_status='I' then v_perm_record.version else null end,
          sickness_note=case when v_status='S' then v_sickness else null end,
          reviewed_permission_id=case when v_status='A' then nullif(v_entry->>'reviewed_permission_id','')::uuid else null end,
          reviewed_permission_version=case when v_status='A' then nullif(v_entry->>'reviewed_permission_version','')::int else null end,
          review_reason=case when v_status='A' then nullif(btrim(coalesce(v_entry->>'review_reason','')),'') else null end,
          updated_by=v_actor,updated_at=now()
          where r.session_id=v_s.id and r.student_id=v_student;
        v_changed:=v_changed+1;
      end loop;
    elsif p_action='finalize' then
      if p_data->>'confirm_held' is distinct from 'true' or v_s.roster_digest<>v_digest
         or exists(select 1 from private.d26_m1_attendance_records r where r.session_id=v_s.id and r.status is null) then
        raise exception 'Finalisasi memerlukan semua status dan roster terbaru' using errcode='PT409'; end if;
      if exists(select 1 from private.d26_m1_attendance_records r
        where r.session_id=v_s.id and r.status='I' and not exists(
          select 1 from public.m2_permission_requests pr where pr.id=r.permission_request_id
           and pr.student_id=r.student_id and pr.event_id=v_s.event_id and pr.status='approved')) then
        raise exception 'Persetujuan izin berubah' using errcode='PT409'; end if;
      if exists (select 1 from private.d26_m1_attendance_records r
        join public.m2_permission_requests pr on pr.student_id=r.student_id
           and pr.event_id=v_s.event_id and pr.status='approved'
        where r.session_id=v_s.id and r.status='A' and
         (r.reviewed_permission_id is distinct from pr.id or
          r.reviewed_permission_version is distinct from pr.version)) then
        raise exception 'Alpa dengan izin approved belum ditinjau' using errcode='PT409'; end if;
      update private.d26_m1_attendance_sessions set state='final',held_confirmation=true,
        finalized_at=now() where id=v_s.id;
      v_changed:=1;
    end if;
    if v_changed=0 then raise exception 'Perintah tanpa perubahan' using errcode='22023'; end if;
    update private.d26_m1_attendance_sessions set version=version+1,
      event_revision=case when p_action='correct' and p_data->>'confirm_event_review'='true'
        then v_event.revision else event_revision end,
      updated_by=v_actor,updated_at=now() where id=v_s.id;
    select * into v_s from private.d26_m1_attendance_sessions where id=v_s.id;
  end if;

  v_new:=v_s.version;
  v_receipt:=jsonb_build_object('contract_version',1,'ok',true,'action',p_action,
    'session_id',v_s.id,'resulting_version',v_new,'request_key',v_request,
    'replayed',false,'server_now',now());
  insert into private.d26_m1_attendance_audit(session_id,actor_id,app_session_id,capacity,
      action,reason,previous_version,resulting_version,request_key,payload_hash,receipt,safe_delta)
    values(v_s.id,v_actor,v_app,'instructor',p_action,nullif(v_reason,''),v_expected,
      v_new,v_request,v_hash,v_receipt,jsonb_build_object('entries_changed',v_changed));

  if p_action='finalize' then
    insert into public.m2_notifications(user_id,period_id,event_key,title,body,target,category,created_at)
      select r.student_id,v_s.period_id,'d26-attendance:'||v_s.id::text||':'||v_new::text,
        'Presensi simulasi telah dipublikasikan','Lihat status kehadiran kelas pada aplikasi.',
        'attendance','attendance',now()
        from private.d26_m1_attendance_records r where r.session_id=v_s.id
      on conflict(user_id,period_id,event_key) do nothing;
  elsif p_action='correct' then
    insert into public.m2_notifications(user_id,period_id,event_key,title,body,target,category,created_at)
      select distinct (x->>'student_id')::uuid,v_s.period_id,
        'd26-attendance:'||v_s.id::text||':'||v_new::text,
        'Presensi simulasi diperbarui','Lihat status kehadiran kelas terbaru.',
        'attendance','attendance',now()
        from jsonb_array_elements(p_data->'entries') x
      on conflict(user_id,period_id,event_key) do nothing;
  end if;
  return v_receipt;
end $$;

create function private.d26_m1_attendance_notice_impl(p_notification_id uuid)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_n public.m2_notifications; v_s uuid;
begin
  perform private.d26_m1_attendance_actor();
  select * into v_n from public.m2_notifications
   where id=p_notification_id and user_id=auth.uid() and category='attendance';
  if not found then raise exception 'Notifikasi tidak tersedia' using errcode='42501'; end if;
  v_s:=split_part(v_n.event_key,':',2)::uuid;
  return private.d26_m1_attendance_read_impl('own_detail',v_n.period_id,
       jsonb_build_object('session_id',v_s),null,50);
end $$;

-- API publik: invoker wrapper, helper private memeriksa session dan scope setiap panggilan.
create function public.d26_m1_attendance_capabilities(p_period text,p_cursor jsonb default null,p_limit integer default 50)
returns jsonb language sql security invoker set search_path='' as $$
  select private.d26_m1_attendance_capabilities_impl(p_period,p_cursor,p_limit);
$$;
create function public.d26_m1_attendance_read(p_mode text,p_period text,p_filters jsonb default '{}'::jsonb,
  p_cursor jsonb default null,p_limit integer default 50)
returns jsonb language sql security invoker set search_path='' as $$
  select private.d26_m1_attendance_read_impl(p_mode,p_period,p_filters,p_cursor,p_limit);
$$;
create function public.d26_m1_attendance_command(p_action text,p_data jsonb)
returns jsonb language sql security invoker set search_path='' as $$
  select private.d26_m1_attendance_command_impl(p_action,p_data);
$$;
create function public.d26_m1_attendance_notice(p_notification_id uuid)
returns jsonb language sql security invoker set search_path='' as $$
  select private.d26_m1_attendance_notice_impl(p_notification_id);
$$;

-- PostgreSQL memberi EXECUTE ke PUBLIC secara default: cabut SEMUA sebelum grant terbatas.
revoke all on function private.d26_m1_attendance_actor(),
 private.d26_m1_attendance_instructor(text), private.d26_m1_attendance_roster(text,text),
 private.d26_m1_attendance_can_read(uuid,text,text,text),
 private.d26_m1_attendance_capabilities_impl(text,jsonb,integer),
 private.d26_m1_attendance_read_impl(text,text,jsonb,jsonb,integer),
 private.d26_m1_attendance_command_impl(text,jsonb),
 private.d26_m1_attendance_notice_impl(uuid) from public, anon;
revoke all on function public.d26_m1_attendance_capabilities(text,jsonb,integer),
 public.d26_m1_attendance_read(text,text,jsonb,jsonb,integer),
 public.d26_m1_attendance_command(text,jsonb),
 public.d26_m1_attendance_notice(uuid) from public, anon;
grant execute on function public.d26_m1_attendance_capabilities(text,jsonb,integer),
 public.d26_m1_attendance_read(text,text,jsonb,jsonb,integer),
 public.d26_m1_attendance_command(text,jsonb),
 public.d26_m1_attendance_notice(uuid) to authenticated;
grant execute on function private.d26_m1_attendance_capabilities_impl(text,jsonb,integer),
 private.d26_m1_attendance_read_impl(text,text,jsonb,jsonb,integer),
 private.d26_m1_attendance_command_impl(text,jsonb),
 private.d26_m1_attendance_notice_impl(uuid) to authenticated;

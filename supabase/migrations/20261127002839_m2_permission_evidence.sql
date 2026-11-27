-- Planning 6.3. Additive; no academic rows or existing M1 Storage policies changed.
create table public.m2_permission_files (
 id uuid primary key default gen_random_uuid(),
 request_id uuid not null references public.m2_permission_requests(id),
 upload_key uuid not null,
 file_name text not null check(length(file_name) between 1 and 120 and file_name !~ '[[:cntrl:]/]' and position(chr(92) in file_name)=0),
 mime_type text not null check(mime_type in ('application/pdf','image/jpeg','image/png')),
 size_bytes integer not null check(size_bytes between 1 and 524288),
 sha256 text not null check(sha256 ~ '^[0-9a-f]{64}$'),
 path text not null unique,
 state text not null default 'pending' check(state in ('pending','ready','cancelled')),
 created_at timestamptz not null default now(), ready_at timestamptz,
 unique(request_id,upload_key)
);
alter table public.m2_permission_files enable row level security;
revoke all on public.m2_permission_files from public,anon,authenticated;
grant select on public.m2_permission_files to authenticated;
create policy permission_file_read on public.m2_permission_files for select to authenticated
 using(state <> 'cancelled' and private.m2_permission_access(request_id));

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values('permission-evidence','permission-evidence',false,524288,array['application/pdf','image/jpeg','image/png']);
-- All bytes go through the authenticated gateway. No signed/public URLs or client uploads.
create policy permission_evidence_gateway_only on storage.objects as restrictive
 for all to anon,authenticated using(bucket_id <> 'permission-evidence')
 with check(bucket_id <> 'permission-evidence');

create function private.m2_permission_file(p_action text,p_data jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare r public.m2_permission_requests; f public.m2_permission_files; fid uuid;
begin
 if not private.profile_session_valid() then raise exception 'Sesi tidak valid' using errcode='42501'; end if;
 if p_action is null or p_action not in ('reserve','finish','cancel') then
   raise exception 'Operasi lampiran tidak valid' using errcode='22023'; end if;
 select * into r from public.m2_permission_requests where id=(p_data->>'request_id')::uuid for update;
 if r.id is null or r.student_id<>auth.uid() or not private.m2_permission_access(r.id) then
   raise exception 'Akses lampiran ditolak' using errcode='42501'; end if;
 if r.status<>'draft' then raise exception 'Lampiran pengajuan final terkunci' using errcode='PT409'; end if;
 if p_action='reserve' then
   select * into f from public.m2_permission_files where request_id=r.id and upload_key=(p_data->>'upload_key')::uuid;
   if f.id is not null then
     if f.state='cancelled' or f.file_name is distinct from p_data->>'file_name'
       or f.mime_type is distinct from p_data->>'mime_type' or f.size_bytes is distinct from (p_data->>'size_bytes')::int
       or f.sha256 is distinct from p_data->>'sha256' then
       raise exception 'Kunci unggahan sudah digunakan' using errcode='PT409'; end if;
     return to_jsonb(f)||jsonb_build_object('request_version',r.version);
   end if;
 else
   select * into f from public.m2_permission_files where id=(p_data->>'id')::uuid and request_id=r.id;
   if f.id is null then raise exception 'Lampiran tidak tersedia' using errcode='42501'; end if;
   if (p_action='finish' and f.state='ready') or (p_action='cancel' and f.state='cancelled') then
     return to_jsonb(f)||jsonb_build_object('request_version',r.version); end if;
 end if;
 if r.version is distinct from (p_data->>'version')::int then
   raise exception 'Versi pengajuan berubah' using errcode='PT409'; end if;
 if p_action='reserve' then
   if (select count(*) from public.m2_permission_files where request_id=r.id and state<>'cancelled')>=3
     or (select count(*) from public.m2_permission_files where request_id=r.id)>=12 then
     raise exception 'Maksimal 3 lampiran aktif dan 12 percobaan per draf' using errcode='22023'; end if;
   fid:=gen_random_uuid();
   insert into public.m2_permission_files(id,request_id,upload_key,file_name,mime_type,size_bytes,sha256,path)
    values(fid,r.id,(p_data->>'upload_key')::uuid,p_data->>'file_name',p_data->>'mime_type',
      (p_data->>'size_bytes')::int,p_data->>'sha256',r.student_id::text||'/'||r.id::text||'/'||fid::text) returning * into f;
 elsif p_action='finish' then
   if f.state<>'pending' or not exists(select 1 from storage.objects o
     where o.bucket_id='permission-evidence' and o.name=f.path
       and (o.metadata->>'size')::bigint=f.size_bytes and o.metadata->>'mimetype'=f.mime_type) then
     raise exception 'Unggahan belum terverifikasi' using errcode='22023'; end if;
   update public.m2_permission_files set state='ready',ready_at=now() where id=f.id returning * into f;
 else
   update public.m2_permission_files set state='cancelled' where id=f.id returning * into f;
 end if;
 update public.m2_permission_requests set version=version+1,updated_at=now() where id=r.id;
 perform private.m2_permission_record(r.id,'student','draft','Lampiran: '||p_action);
 return to_jsonb(f)||jsonb_build_object('request_version',r.version+1);
end $$;
create function public.m2_permission_file(p_action text,p_data jsonb) returns jsonb
language sql security invoker set search_path='' as $$ select private.m2_permission_file(p_action,p_data) $$;
revoke all on function private.m2_permission_file(text,jsonb),public.m2_permission_file(text,jsonb) from public,anon,authenticated;
grant execute on function private.m2_permission_file(text,jsonb),public.m2_permission_file(text,jsonb) to authenticated;

create function private.m2_permission_evidence_guard() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if old.status='draft' and new.status<>'draft' and exists(
   select 1 from public.m2_permission_files where request_id=old.id and state='pending') then
   raise exception 'Selesaikan atau batalkan lampiran yang tertunda sebelum mengajukan' using errcode='22023';
 end if;
 return new;
end $$;
revoke all on function private.m2_permission_evidence_guard() from public,anon,authenticated;
create trigger permission_evidence_guard before update of status on public.m2_permission_requests
 for each row execute function private.m2_permission_evidence_guard();
create or replace function public.m2_permission_inbox() returns jsonb
language sql stable security invoker set search_path='' as $$
 select private.m2_permission_inbox() || jsonb_build_object('attachments_supported',true,
 'attachments',coalesce((select jsonb_agg(to_jsonb(f) order by f.created_at,f.id) from public.m2_permission_files f),'[]'::jsonb))
$$;

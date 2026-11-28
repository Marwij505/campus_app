-- F-02: safe personal first-payment publication versus registration/KRS closures.
-- Local review only; DO NOT apply to Supabase Cloud before explicit approval.
-- No DML touches existing operational rows. Existing first_due stays immutable.
-- Reg policy: a NEW personal 1-month notice is offered only when it can finish
-- by both academic closing timestamps. Otherwise, staff review is required.
-- Existing invoices/notice due dates retain their previous contract; they are
-- flagged for review rather than retroactively cancelled or shortened.
-- Payment simulation remains the only supported payment mode.

create or replace function private.m2_sync(u uuid,p text) returns void language plpgsql set search_path='' as $$
declare r public.m2_registrations; per public.m2_periods; t timestamptz; x record; days int; cfg private.m2_configuration;
begin
 select * into strict r from public.m2_registrations where user_id=u and period_id=p for update;
 select * into strict per from public.m2_periods where id=p; t:=private.m2_now(r);
 select * into strict cfg from private.m2_configuration;
 if r.semester>1 and r.notice_at is null and r.initial_paid_at is null
    and r.status='inactive' and t>=per.registration_opens then
  -- No fictitious personal publication if a full calendar month cannot fit
  -- before BOTH immutable academic closing times. Never backdate a notice.
  if t<least(per.registration_closes,per.krs_closes)
     and private.m2_month(t,1)<=least(per.registration_closes,per.krs_closes) then
   update public.m2_registrations set notice_at=t,first_due=private.m2_month(t,1)
    where user_id=u and period_id=p returning * into r;
   perform private.m2_notify(u,p,'first-open','Pembayaran pertama dibuka',
    'Tenggat: '||to_char(r.first_due at time zone 'Asia/Jakarta','DD Mon YYYY HH24:MI')||' WIB',
    'Pembayaran','registration',t);
  else
   -- The academic window is too short. Do not create a misleading deadline,
   -- bill, or automatic leave; an authorized academic decision is necessary.
   perform private.m2_notify(u,p,'f02-window-review','Registrasi memerlukan petugas akademik',
    'Satu bulan kalender tidak tersedia sebelum penutupan registrasi/KRS. '
    ||'Tidak ada tenggat personal atau cuti otomatis baru. Hubungi petugas akademik.',
    'Registrasi','registration',t);
  end if;
 end if;
 -- Legacy personal notices remain immutable. Surface any existing mismatch
 -- transparently instead of changing paid invoices or approved KRS retroactively.
 if r.semester>1 and r.first_due is not null
    and r.first_due>least(per.registration_closes,per.krs_closes)
    and r.initial_paid_at is null then
  perform private.m2_notify(u,p,'f02-legacy-review','Tenggat pembayaran dan kalender akademik tidak selaras',
   'Tenggat pembayaran pribadi melampaui penutupan registrasi/KRS. '
   ||'Pembayaran tidak memperpanjang KRS secara otomatis; hubungi petugas akademik.',
   'Registrasi','registration',t);
 end if;
 if r.first_due is not null and t>=r.first_due and r.initial_paid_at is null
   and r.status not in ('active','leave_pending','leave_approved','auto_leave') then
  update public.m2_registrations set status='auto_leave',reason='Tenggat Pembayaran Terlewat',version=version+1 where user_id=u and period_id=p returning * into r;
  perform private.m2_notify(u,p,'auto-leave','Cuti Otomatis — Tenggat Pembayaran Terlewat','Hubungi petugas akademik untuk rekonsiliasi.','Registrasi','registration',t);
  insert into private.m2_audit(actor,user_id,period_id,action,reason,reference)
  values(auth.uid(),u,p,'auto_leave','Tenggat pembayaran pertama terlewat',p);
 end if;
 for x in update public.m2_payments pay set status='expired'
  from public.m2_installments ins,public.m2_invoices inv where pay.installment_id=ins.id and ins.invoice_id=inv.id
  and inv.user_id=u and inv.period_id=p and pay.channel='qris' and pay.status='pending' and pay.expires_at<=t returning pay.id loop
  perform private.m2_notify(u,p,'expired:'||x.id,'QRIS simulasi kedaluwarsa','','Pembayaran','payment',t);
 end loop;
 for x in select ins.*,inv.cancelled,a.payment_id from public.m2_installments ins join public.m2_invoices inv on inv.id=ins.invoice_id
 left join public.m2_allocations a on a.installment_id=ins.id where inv.user_id=u and inv.period_id=p and not inv.cancelled and a.payment_id is null loop
  if x.ordinal=1 and r.status in ('auto_leave','leave_approved') then continue; end if;
  if t>=x.due_at then
   perform private.m2_notify(u,p,'overdue:'||x.id,'Pembayaran tertunggak','Saldo masih terutang; periksa tagihan.','Pembayaran','payment',t);
  else
   foreach days in array cfg.reminder_days loop
    if t>=x.due_at-make_interval(days=>days) then
     perform private.m2_notify(u,p,'due:'||x.id||':'||days,'Tenggat pembayaran mendekat','','Pembayaran','payment',t);
    end if;
   end loop;
  end if;
 end loop;
 if r.status not in ('leave_pending','leave_approved','auto_leave') then
  if t>=per.registration_opens and t<per.registration_closes and r.status<>'active' then
   perform private.m2_notify(u,p,'reg-open','Registrasi semester dibuka','','Registrasi','registration',t);
   foreach days in array cfg.reminder_days loop
    if t>=per.registration_closes-make_interval(days=>days) then
     perform private.m2_notify(u,p,'reg-close:'||days,'Registrasi segera ditutup','','Registrasi','registration',t);
    end if;
    if r.first_due is not null and t<r.first_due and t>=r.first_due-make_interval(days=>days) then
     perform private.m2_notify(u,p,'first-due:'||days,'Tenggat pembayaran pertama mendekat','','Pembayaran','payment',t);
    end if;
   end loop;
  end if;
  if r.status='active' and t>=per.krs_opens and t<per.krs_closes and not exists(select 1 from public.m2_krs where user_id=u and period_id=p and status='approved') then
   perform private.m2_notify(u,p,'krs-open','Pengisian KRS dibuka','','KRS','krs',t);
   foreach days in array cfg.reminder_days loop
    if t>=per.krs_closes-make_interval(days=>days) then
     perform private.m2_notify(u,p,'krs-close:'||days,'Pengisian KRS segera ditutup','','KRS','krs',t);
    end if;
   end loop;
  end if;
  if exists(select 1 from public.m2_krs where user_id=u and period_id=p and status='approved') then
   perform private.m2_notify(u,p,'schedule-published','Jadwal pribadi diterbitkan','Rencana/realisasi dan ujian tersedia sesuai KRS sah.','Jadwal Kuliah','schedule',t);
  end if;
  for x in select e.* from public.m2_events e join public.m2_krs_items i on i.offering_id=e.offering_id
   join public.m2_krs k using(user_id,period_id) where i.user_id=u and i.period_id=p and k.status='approved' and not e.cancelled
   and e.published_at<=t and e.starts_at>t and e.starts_at<=t+case when e.kind='class' then cfg.class_lead else cfg.exam_lead end loop
   perform private.m2_notify(u,p,'event:'||x.id||':'||x.revision,'Pengingat '||case when x.kind='class' then 'kuliah' else upper(x.kind) end,'Lihat jadwal terbaru.','Jadwal Kuliah','schedule',t);
  end loop;
 end if;
end $$;

create or replace function private.m2_command(p_action text,p_period text,p_data jsonb default '{}') returns jsonb
language plpgsql security definer set search_path='' as $$
declare u uuid:=coalesce((p_data->>'student_id')::uuid,auth.uid()); r public.m2_registrations;
 per public.m2_periods; t timestamptz; inv public.m2_invoices; ins public.m2_installments;
 pay public.m2_payments; kr public.m2_krs; ev public.m2_events; lr public.m2_leave_requests;
 permission text; amount bigint; n int; j int; due timestamptz; ids text[]; x record; result jsonb:='{}';
begin
 permission:=case p_action when 'decide_leave' then 'academic' when 'decide_krs' then 'validator'
 when 'verify_payment' then 'finance' when 'reconcile' then 'reconcile' when 'publish_event' then 'academic' end;
 if not private.m2_authorized(u,permission) then raise exception 'Accès interdit / sesi tidak valid' using errcode='42501'; end if;
 select * into strict r from public.m2_registrations where user_id=u and period_id=p_period for update;
 select * into strict per from public.m2_periods where id=p_period;
 perform private.m2_sync(u,p_period);
 select * into strict r from public.m2_registrations where user_id=u and period_id=p_period; t:=private.m2_now(r);
 -- Domain rejection rolls back this command, but retains deadline reconciliation above.
 begin
 if p_action='read_notification' then
  update public.m2_notifications set read_at=coalesce(read_at,t) where user_id=u and period_id=p_period and id=(p_data->>'id')::uuid;
 elsif p_action in ('register','request_leave') then
  if t<per.registration_opens or t>=per.registration_closes or r.status in ('auto_leave','leave_approved','leave_pending') then raise exception 'Registrasi ditutup atau tertahan cuti'; end if;
  if p_action='register' and r.semester>1 and (r.first_due is null
    or r.first_due>least(per.registration_closes,per.krs_closes)) then
   raise exception 'Tenggat satu bulan tidak muat sebelum penutupan registrasi/KRS. Hubungi petugas akademik' using errcode='P0001';
  end if;
  if r.initial_paid_at is not null then raise exception 'Perubahan setelah pembayaran harus ditangani petugas'; end if;
  if exists(select 1 from public.m2_payments pay0 join public.m2_installments ins0 on ins0.id=pay0.installment_id join public.m2_invoices inv0 on inv0.id=ins0.invoice_id
   where inv0.user_id=u and inv0.period_id=p_period and pay0.status in ('pending','review','paid','reconcile')) then raise exception 'Selesaikan/batalkan transaksi sebelum mengganti pilihan'; end if;
  if p_action='request_leave' then
   if not r.leave_eligible then raise exception 'Fixture ini tidak memenuhi kelayakan cuti demo'; end if;
   insert into public.m2_leave_requests(user_id,period_id,reason,created_at) values(u,p_period,p_data->>'reason',t);
   update public.m2_registrations set status='leave_pending',version=version+1 where user_id=u and period_id=p_period;
   update public.m2_invoices set cancelled=true where user_id=u and period_id=p_period;
   perform private.m2_notify(u,p_period,'leave-request:'||r.version,'Pengajuan cuti diterima','','Registrasi','registration',t);
  else
   if p_data->>'track' not in ('regular','employee') or p_data->>'track' is null then raise exception 'Pilih Reguler/Karyawan'; end if;
   if r.track is distinct from p_data->>'track' then
    update public.m2_invoices set cancelled=true where user_id=u and period_id=p_period;
   end if;
   update public.m2_registrations set track=p_data->>'track',reason=null,version=version+1 where user_id=u and period_id=p_period;
  end if;
 elsif p_action='decide_leave' then
  select * into strict lr from public.m2_leave_requests where id=(p_data->>'id')::uuid and user_id=u and period_id=p_period for update;
  if lr.status<>'submitted' then return jsonb_build_object('ok',true); end if;
  if p_data->>'decision' not in ('approved','rejected') or length(trim(coalesce(p_data->>'reason','')))<3 then raise exception 'Keputusan dan alasan wajib'; end if;
  update public.m2_leave_requests set status=p_data->>'decision',decided_by=auth.uid(),decision_reason=p_data->>'reason',decided_at=t where id=lr.id;
  update public.m2_registrations set status=case when p_data->>'decision'='approved' then 'leave_approved' when status='auto_leave' then 'auto_leave' else 'inactive' end,
   reason=p_data->>'reason',version=version+1 where user_id=u and period_id=p_period;
  perform private.m2_notify(u,p_period,'leave-decision:'||lr.id,'Keputusan cuti: '||(p_data->>'decision'),p_data->>'reason','Registrasi','registration',t);
 elsif p_action in ('plan','preview_plan') then
  if r.semester>1 and (r.first_due is null
    or r.first_due>least(per.registration_closes,per.krs_closes)) then
   raise exception 'Skema pembayaran perlu penanganan akademik: tenggat personal melampaui penutupan registrasi/KRS' using errcode='P0001';
  end if;
  n:=(p_data->>'count')::int;
  if n is null or n not in (1,3,6) or r.track is null or r.status<>'inactive' or r.initial_paid_at is not null
   or t<per.registration_opens or t>=per.registration_closes then raise exception 'Skema tidak tersedia atau sudah terkunci'; end if;
  select * into inv from public.m2_invoices where user_id=u and period_id=p_period and not cancelled;
  if inv.id is not null and inv.plan=n and p_action='plan' then return jsonb_build_object('ok',true,'invoice_id',inv.id); end if;
  if exists(select 1 from public.m2_payments pay0 join public.m2_installments ins0 on ins0.id=pay0.installment_id where ins0.invoice_id=inv.id and pay0.status in ('pending','review','paid','reconcile')) then raise exception 'Transaksi harus diselesaikan/dibatalkan dahulu'; end if;
  if p_action='plan' then update public.m2_invoices set cancelled=true where user_id=u and period_id=p_period and not cancelled; end if;
  amount:=private.m2_tuition(r.program,r.semester);
  due:=coalesce(r.first_due,per.registration_closes);
  if p_action='preview_plan' then
   return jsonb_build_object('ok',true,'principal',amount,'fee',0,'count',n,'installments',
    (select jsonb_agg(jsonb_build_object('ordinal',k,'amount',amount/n+case when k<=amount%n then 1 else 0 end,'due_at',private.m2_month(due,k-1)) order by k) from generate_series(1,n) k));
  end if;
  insert into public.m2_invoices(user_id,period_id,principal,plan,created_at) values(u,p_period,amount,n,t) returning * into inv;
  for j in 1..n loop
   insert into public.m2_installments(invoice_id,ordinal,amount,due_at) values(inv.id,j,amount/n+case when j<=amount%n then 1 else 0 end,private.m2_month(due,j-1));
  end loop;
  perform private.m2_notify(u,p_period,'invoice:'||inv.id,'Tagihan simulasi terbit','Skema '||n||' kali; biaya kanal Rp0.','Pembayaran','payment',t);
  result:=jsonb_build_object('invoice_id',inv.id);
 elsif p_action='create_payment' then
  if not r.demo then raise exception 'Pembayaran hanya tersedia pada fixture simulasi yang diotorisasi'; end if;
  select i.* into strict ins from public.m2_installments i join public.m2_invoices v on v.id=i.invoice_id
   where i.id=(p_data->>'installment_id')::uuid and v.user_id=u and v.period_id=p_period and not v.cancelled;
  select * into pay from public.m2_payments where installment_id=ins.id and request_key=(p_data->>'request_key')::uuid;
  if pay.id is not null then
   if pay.channel is distinct from p_data->>'channel' then raise exception 'Kunci permintaan sudah dipakai untuk kanal lain'; end if;
   return jsonb_build_object('ok',true,'payment_id',pay.id);
  end if;
  if r.status in ('auto_leave','leave_pending','leave_approved') or (ins.ordinal=1 and t>=coalesce(r.first_due,per.registration_closes)) then raise exception 'Pembayaran pertama ditutup; hubungi petugas'; end if;
  if exists(select 1 from public.m2_allocations where installment_id=ins.id) then raise exception 'Cicilan sudah dibayar'; end if;
  if exists(select 1 from public.m2_installments i where i.invoice_id=ins.invoice_id and i.ordinal<ins.ordinal and not exists(select 1 from public.m2_allocations a where a.installment_id=i.id)) then raise exception 'Bayar cicilan sebelumnya dahulu'; end if;
  if p_data->>'channel'='qris' and ins.amount>(select qris_limit from private.m2_configuration) then raise exception 'Nominal melebihi batas simulator QRIS; gunakan BCA'; end if;
  insert into public.m2_payments(installment_id,request_key,channel,amount,expires_at,created_at)
   values(ins.id,(p_data->>'request_key')::uuid,p_data->>'channel',ins.amount,least(t+interval '30 minutes',case when ins.ordinal=1 then coalesce(r.first_due,per.registration_closes) else t+interval '30 minutes' end),t)
   on conflict(installment_id,request_key) do nothing returning * into pay;
  if pay.id is null then select * into pay from public.m2_payments where installment_id=ins.id and request_key=(p_data->>'request_key')::uuid; end if;
  result:=jsonb_build_object('payment_id',pay.id);
 elsif p_action in ('submit_evidence','cancel_payment','fail_payment','verify_payment','reconcile') then
  select pay0.* into strict pay from public.m2_payments pay0 join public.m2_installments i on i.id=pay0.installment_id join public.m2_invoices v on v.id=i.invoice_id
   where pay0.id=(p_data->>'id')::uuid and v.user_id=u and v.period_id=p_period for update of pay0;
  select * into strict ins from public.m2_installments where id=pay.installment_id;
  select * into strict inv from public.m2_invoices where id=ins.invoice_id;
  if not r.demo then raise exception 'Penyedia produksi/sandbox belum dikonfigurasi'; end if;
  if p_action in ('cancel_payment','fail_payment') then
   if pay.status<>'pending' then raise exception 'Transaksi tidak dapat dibatalkan/digagalkan'; end if;
   if p_action='fail_payment' and pay.channel<>'qris' then raise exception 'Hanya simulator QRIS'; end if;
   update public.m2_payments set status=case p_action when 'cancel_payment' then 'cancelled' else 'failed' end where id=pay.id;
   perform private.m2_notify(u,p_period,p_action||':'||pay.id,'Transaksi simulasi '||case p_action when 'cancel_payment' then 'dibatalkan' else 'gagal' end,'','Pembayaran','payment',t);
  elsif p_action='submit_evidence' then
   if pay.channel<>'bca' or pay.status not in ('pending','review') or length(trim(coalesce(p_data->>'reference','')))<3 then raise exception 'Bukti/referensi BCA tidak valid'; end if;
   update public.m2_payments set status='review',evidence=p_data->>'reference' where id=pay.id;
   perform private.m2_notify(u,p_period,'review:'||pay.id,'BCA menunggu verifikasi','Bukti bukan pelunasan.','Pembayaran','payment',t);
  else
   if pay.status='paid' then return jsonb_build_object('ok',true); end if;
   if length(trim(coalesce(p_data->>'reason','')))<3 then raise exception 'Alasan verifikasi wajib'; end if;
   if p_data->>'decision'='rejected' and p_action='verify_payment' then
    if pay.status not in ('pending','review') then raise exception 'Status tidak dapat ditolak'; end if;
    update public.m2_payments set status='rejected',verification_reason=p_data->>'reason',verified_by=auth.uid() where id=pay.id;
    perform private.m2_notify(u,p_period,'rejected:'||pay.id,'Pembayaran ditolak',p_data->>'reason','Pembayaran','payment',t);
   else
    if p_data->>'decision' is distinct from 'approved' or (p_data->>'amount')::bigint is distinct from pay.amount or p_data->>'currency' is distinct from 'IDR'
     or p_data->>'reference' is distinct from pay.id::text or length(trim(coalesce(p_data->>'bank_reference','')))<3 then raise exception 'Nominal/mata uang/referensi tidak cocok'; end if;
    due:=(p_data->>'paid_at')::timestamptz;
    if due is null or due>t or due<pay.created_at then raise exception 'Waktu pembayaran tidak valid'; end if;
    if pay.status in ('cancelled','failed','rejected') then raise exception 'Status final tidak menerima pembayaran; investigasi diperlukan'; end if;
    if p_action='reconcile' and pay.status<>'reconcile' then raise exception 'Tidak ada rekonsiliasi tertunda'; end if;
    if p_action='reconcile' and (pay.paid_at is distinct from due or pay.bank_reference is distinct from p_data->>'bank_reference') then raise exception 'Rekonsiliasi harus mempertahankan bukti terverifikasi'; end if;
    update public.m2_payments set bank_reference=p_data->>'bank_reference',paid_at=due,verified_by=auth.uid(),verification_reason=p_data->>'reason' where id=pay.id;
    if inv.cancelled or exists(select 1 from public.m2_allocations where installment_id=ins.id)
     or (p_action<>'reconcile' and ((ins.ordinal=1 and (t>=coalesce(r.first_due,per.registration_closes) or r.status<>'inactive')) or due>=pay.expires_at)) then
     update public.m2_payments set status='reconcile' where id=pay.id;
     perform private.m2_notify(u,p_period,'reconcile:'||pay.id,'Pembayaran perlu rekonsiliasi','Saldo belum dibukukan ganda.','Pembayaran','payment',t);
    else
     insert into public.m2_allocations(installment_id,payment_id,amount,allocated_at) values(ins.id,pay.id,pay.amount,t);
     update public.m2_payments set status='paid' where id=pay.id;
     if ins.ordinal=1 and due<coalesce(r.first_due,per.registration_closes) and r.status not in ('leave_pending','leave_approved') then
      update public.m2_registrations set status='active',initial_paid_at=due,reason=null,version=version+1 where user_id=u and period_id=p_period;
      perform private.m2_notify(u,p_period,'activated','Semester aktif','Cicilan pertama terverifikasi. Sisa kewajiban tetap berlaku.','KRS','registration',t);
     end if;
     perform private.m2_notify(u,p_period,'paid:'||pay.id,'Pembayaran terverifikasi','','Pembayaran','payment',t);
     if not exists(select 1 from public.m2_installments i where i.invoice_id=inv.id and not exists(select 1 from public.m2_allocations a where a.installment_id=i.id)) then
      perform private.m2_notify(u,p_period,'settled:'||inv.id,'Tagihan lunas','Hapus pengingat lama dari kalender perangkat.','Pembayaran','payment',t);
     end if;
    end if;
   end if;
  end if;
 elsif p_action in ('save_krs','submit_krs','decide_krs') then
  select * into kr from public.m2_krs where user_id=u and period_id=p_period;
  if p_action='save_krs' then
   if kr.status in ('submitted','approved') then raise exception 'KRS terkunci'; end if;
   if coalesce(kr.version,0) is distinct from (p_data->>'version')::int then raise exception 'KRS berubah; muat ulang'; end if;
   select array_agg(value) into ids from jsonb_array_elements_text(p_data->'offering_ids');
   perform private.m2_validate_krs(u,p_period,ids);
   insert into public.m2_krs(user_id,period_id,updated_at) values(u,p_period,t)
    on conflict(user_id,period_id) do update set status='draft',version=m2_krs.version+1,updated_at=t;
   delete from public.m2_krs_items where user_id=u and period_id=p_period;
   insert into public.m2_krs_items(user_id,period_id,offering_id) select u,p_period,unnest(ids);
  else
   if kr.version is distinct from (p_data->>'version')::int then raise exception 'KRS berubah; muat ulang'; end if;
   select array_agg(offering_id) into ids from public.m2_krs_items where user_id=u and period_id=p_period;
   perform private.m2_validate_krs(u,p_period,ids);
   if p_action='submit_krs' then
    if kr.status not in ('draft','revision') then raise exception 'KRS tidak dapat diajukan'; end if;
    update public.m2_krs set status='submitted',version=version+1,updated_at=t where user_id=u and period_id=p_period;
    perform private.m2_notify(u,p_period,'krs-submitted:'||kr.version,'Pengajuan KRS diterima','','KRS','krs',t);
   else
    if kr.status<>'submitted' or p_data->>'decision' not in ('approved','revision') or length(trim(coalesce(p_data->>'reason','')))<3 then raise exception 'Keputusan KRS tidak valid'; end if;
    update public.m2_krs set status=p_data->>'decision',reason=p_data->>'reason',decided_by=auth.uid(),version=version+1,updated_at=t where user_id=u and period_id=p_period;
    perform private.m2_notify(u,p_period,'krs-decided:'||kr.version,'KRS '||case when p_data->>'decision'='approved' then 'sah' else 'dikembalikan untuk revisi' end,p_data->>'reason','KRS','krs',t);
   end if;
  end if;
 elsif p_action='publish_event' then
  select e.* into strict ev from public.m2_events e join public.m2_offerings o on o.id=e.offering_id where e.id=p_data->>'id' and o.period_id=p_period for update of e;
  if ev.revision is distinct from (p_data->>'revision')::int or length(trim(coalesce(p_data->>'reason','')))<3 then raise exception 'Versi/alasan perubahan jadwal tidak valid'; end if;
  if (p_data->>'starts_at')::timestamptz<per.starts_at or (p_data->>'ends_at')::timestamptz>per.ends_at then raise exception 'Jadwal harus berada dalam periode akademik'; end if;
  update public.m2_events set starts_at=(p_data->>'starts_at')::timestamptz,ends_at=(p_data->>'ends_at')::timestamptz,
   room=p_data->>'room',mode=p_data->>'mode',cancelled=coalesce((p_data->>'cancelled')::boolean,false),change_reason=p_data->>'reason',revision=revision+1,published_at=t where id=ev.id;
  for x in select i.user_id from public.m2_krs_items i join public.m2_krs k using(user_id,period_id) where i.offering_id=ev.offering_id and k.status='approved' loop
   perform private.m2_notify(x.user_id,p_period,'changed:'||ev.id||':'||(ev.revision+1),'Jadwal berubah/dibatalkan','Perbarui atau hapus salinan kalender perangkat.','Jadwal Kuliah','schedule',t);
  end loop;
 else raise exception 'Aksi tidak dikenal';
 end if;
 insert into private.m2_audit(actor,user_id,period_id,action,reason,reference)
 values(auth.uid(),u,p_period,p_action,p_data->>'reason',coalesce(p_data->>'id',result->>'payment_id',result->>'invoice_id',p_period));
 return jsonb_build_object('ok',true)||result;
 exception when others then return jsonb_build_object('ok',false,'error',case when sqlstate='23505' then 'Referensi sudah dipakai; muat ulang untuk rekonsiliasi' when sqlstate in ('P0001','P0002') then sqlerrm else 'Data tidak valid atau operasi gagal' end);
 end;
end $$;


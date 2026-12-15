begin;
set local search_path=public,extensions;

-- Patient reviews of doctors. One review per finished visit, written only by the
-- patient who owns the appointment, editable by them. Staff can hide a review
-- (moderation) without deleting it. Ratings shown in the app are aggregates of
-- published reviews only.
create table public.doctor_reviews (
 id uuid primary key default gen_random_uuid(),
 clinic_id uuid not null,
 appointment_id uuid not null,
 doctor_id uuid not null,
 patient_id uuid not null,
 rating smallint not null check(rating between 1 and 5),
 comment text check(comment is null or char_length(comment)<=1000),
 status text not null default 'published' check(status in ('published','hidden')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(appointment_id),
 foreign key(clinic_id,appointment_id) references public.appointments(clinic_id,id)
);
create index doctor_reviews_doctor on public.doctor_reviews(clinic_id,doctor_id) where status='published';
create trigger touch_updated_at before update on public.doctor_reviews for each row execute function public.touch_updated_at();
alter table public.doctor_reviews enable row level security;
revoke all on public.doctor_reviews from public,anon,authenticated;
grant select,insert,update on public.doctor_reviews to service_role;

-- Create or update the caller's review of a finished visit.
create function public.patient_review(p_actor uuid,p_clinic uuid,p_appointment uuid,p_rating int,p_comment text default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare a public.appointments;r public.doctor_reviews;body text;
begin
 if p_rating is null or p_rating<1 or p_rating>5 then raise exception 'VALIDATION_ERROR';end if;
 body=nullif(btrim(coalesce(p_comment,'')),'');
 if body is not null and char_length(body)>1000 then raise exception 'VALIDATION_ERROR';end if;
 select * into a from public.appointments where id=p_appointment and clinic_id=p_clinic and patient_id=p_actor for update;
 if not found then raise exception 'NOT_FOUND';end if;
 -- Only visits that actually happened can be reviewed.
 if not (a.status='completed' or a.attendance_status='finished') then raise exception 'INVALID_TRANSITION';end if;
 insert into public.doctor_reviews(clinic_id,appointment_id,doctor_id,patient_id,rating,comment)
  values(p_clinic,p_appointment,a.doctor_id,p_actor,p_rating,body)
  on conflict(appointment_id) do update set rating=excluded.rating,comment=excluded.comment
  returning * into r;
 insert into public.audit_logs(clinic_id,actor_id,action,resource_id) values(p_clinic,p_actor,'review.saved',r.id);
 return jsonb_build_object('id',r.id,'appointment_id',r.appointment_id,'rating',r.rating,'comment',r.comment,'updated_at',r.updated_at);
end$$;
revoke all on function public.patient_review(uuid,uuid,uuid,int,text) from public,anon,authenticated;
grant execute on function public.patient_review(uuid,uuid,uuid,int,text) to service_role;

-- Same definition as 202610120005 plus two trailing rating columns.
create or replace view public.catalog_doctors with(security_invoker=true) as
 select d.id,dc.clinic_id,coalesce(dc.name_override,d.name) as name,coalesce(dc.photo_url,d.photo_url) as photo_url,dc.description,dc.professional_title,dc.experience_years,dc.education,dc.biography,dc.qualifications,
 coalesce(dc.languages,d.languages) as languages,dc.featured,dc.sort_order,
 coalesce(dc.name_override,d.name)->>'ru' as name_ru,coalesce(dc.name_override,d.name)->>'en' as name_en,(coalesce(dc.name_override,d.name)->>'ru')||' '||(coalesce(dc.name_override,d.name)->>'en') as search_text,
 coalesce((select jsonb_agg(jsonb_build_object('id',s.id,'name',s.name) order by s.sort_order,s.id) from public.doctor_specialties ds join public.specialties s on s.clinic_id=ds.clinic_id and s.id=ds.specialty_id and s.active where ds.clinic_id=dc.clinic_id and ds.doctor_id=d.id),'[]') as specialties,
 coalesce((select array_agg(s.id) from public.doctor_specialties ds join public.specialties s on s.clinic_id=ds.clinic_id and s.id=ds.specialty_id and s.active where ds.clinic_id=dc.clinic_id and ds.doctor_id=d.id),array[]::uuid[]) as specialty_ids,
 coalesce((select array_agg(s.id) from public.doctor_services ds join public.catalog_services s on s.clinic_id=ds.clinic_id and s.id=ds.service_id where ds.clinic_id=dc.clinic_id and ds.doctor_id=d.id and ds.active),array[]::uuid[]) as service_ids,
 (select min(s.price_rub) from public.doctor_services ds join public.catalog_services s on s.clinic_id=ds.clinic_id and s.id=ds.service_id where ds.clinic_id=dc.clinic_id and ds.doctor_id=d.id and ds.active) as starting_price_rub,
 (select round(avg(r.rating)::numeric,1) from public.doctor_reviews r where r.clinic_id=dc.clinic_id and r.doctor_id=d.id and r.status='published') as rating,
 (select count(*)::int from public.doctor_reviews r where r.clinic_id=dc.clinic_id and r.doctor_id=d.id and r.status='published') as review_count
 from public.doctor_clinics dc join public.doctors d on d.id=dc.doctor_id join public.clinics c on c.id=dc.clinic_id and c.active where dc.active;
revoke all on public.catalog_doctors from anon,authenticated;
grant select on public.catalog_doctors to service_role;
commit;

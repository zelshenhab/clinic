-- Clinic administrators book any doctor at any time ("outside the schedule"), and staff see
-- every doctor's day (working hours, breaks, blocks, appointments) on one board.

-- Outside-schedule bookings skip working hours, breaks, days off and the booking horizon,
-- but never overlap the doctor's other active appointments.
create function public.booking_override_valid(p_clinic uuid,p_doctor uuid,p_service uuid,p_start timestamptz) returns boolean
language plpgsql security definer set search_path='' as $$
declare s public.services;finish timestamptz;
begin
 if not exists(select 1 from public.clinics where id=p_clinic and active) then return false;end if;
 select s0.* into s from public.services s0 join public.specialties sp on sp.id=s0.specialty_id and sp.clinic_id=s0.clinic_id and sp.active join public.doctor_services ds on ds.clinic_id=s0.clinic_id and ds.service_id=s0.id and ds.doctor_id=p_doctor and ds.active join public.doctor_clinics dc on dc.clinic_id=ds.clinic_id and dc.doctor_id=ds.doctor_id and dc.active where s0.id=p_service and s0.clinic_id=p_clinic and s0.active;
 if not found or p_start<now()-interval '30 minutes' or extract(second from p_start)<>0 then return false;end if;
 finish=p_start+make_interval(mins=>s.duration_minutes);
 return not exists(select 1 from public.appointments a where a.doctor_id=p_doctor and a.status in ('pending','confirmed') and tstzrange(a.starts_at,a.ends_at,'[)')&&tstzrange(p_start,finish,'[)'));
end$$;

create or replace function public.booking_commit(p_actor uuid,p_clinic uuid,p_input jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare a public.appointments;s public.services;doctor uuid=(p_input->>'doctor_id')::uuid;patient uuid=(p_input->>'patient_id')::uuid;service uuid=(p_input->>'service_id')::uuid;start_time timestamptz=(p_input->>'starts_at')::timestamptz;member uuid=nullif(p_input->>'family_member_id','')::uuid;override boolean=coalesce((p_input->>'override')::boolean,false);
begin
 perform pg_advisory_xact_lock(hashtextextended('clinic:'||p_clinic::text,0));
 perform pg_advisory_xact_lock(hashtextextended(doctor::text,0));
 if not exists(select 1 from public.clinic_memberships where clinic_id=p_clinic and user_id=patient) then raise exception 'NOT_FOUND';end if;
 if member is not null and not exists(select 1 from public.family_members where id=member and owner_id=patient and active) then raise exception 'NOT_FOUND';end if;

 select s0.* into s from public.services s0 join public.specialties sp on sp.id=s0.specialty_id and sp.clinic_id=s0.clinic_id join public.doctor_services ds on ds.service_id=s0.id and ds.clinic_id=s0.clinic_id and ds.doctor_id=doctor join public.doctor_clinics dc on dc.clinic_id=ds.clinic_id and dc.doctor_id=ds.doctor_id where s0.id=service and s0.clinic_id=p_clinic for share of s0,sp,ds,dc;

 if not (case when override then public.booking_override_valid(p_clinic,doctor,service,start_time) else public.booking_slot_valid(p_clinic,doctor,service,start_time) end) then raise exception 'SLOT_UNAVAILABLE';end if;
 insert into public.appointments(clinic_id,doctor_id,patient_id,service_id,starts_at,ends_at,status,price_rub,family_member_id) values(p_clinic,doctor,patient,service,start_time,start_time+make_interval(mins=>s.duration_minutes),'pending',s.price_rub,member) returning * into a;
 insert into public.appointment_status_history(clinic_id,appointment_id,status,changed_by) values(p_clinic,a.id,a.status,p_actor);
 insert into public.audit_logs(clinic_id,actor_id,action,resource_id) values(p_clinic,p_actor,case when override then 'appointment.created_outside_schedule' else 'appointment.created' end,a.id);
 return to_jsonb(a);
end$$;

-- Only a clinic administrator (or super administrator) may book outside the schedule.
create or replace function public.admin_book(p_actor uuid,p_clinic uuid,p_input jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform public.admin_access(p_actor,p_clinic,array['CLINIC_ADMIN','RECEPTIONIST']);
 if coalesce((p_input->>'override')::boolean,false) then perform public.admin_access(p_actor,p_clinic,array['CLINIC_ADMIN']);end if;
 return public.booking_commit(p_actor,p_clinic,p_input);
end$$;

-- Patients can never request an outside-schedule booking.
create or replace function public.patient_book(p_actor uuid,p_clinic uuid,p_input jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.patient_profiles where id=p_actor and length(trim(full_name))>=2) then raise exception 'FORBIDDEN';end if;
 if not exists(select 1 from public.clinics where id=p_clinic and active) then raise exception 'NOT_FOUND';end if;
 insert into public.clinic_memberships(clinic_id,user_id) values(p_clinic,p_actor) on conflict(clinic_id,user_id) do nothing;
 if found then insert into public.audit_logs(clinic_id,actor_id,action,resource_id) values(p_clinic,p_actor,'patient.self_joined',p_actor);end if;
 return public.booking_commit(p_actor,p_clinic,(p_input-'patient_id'-'override')||jsonb_build_object('patient_id',p_actor));
end$$;

-- One clinic-local day for every active doctor: weekly shifts with breaks, exceptions and appointments.
create function public.admin_day_board(p_actor uuid,p_clinic uuid,p_day date) returns jsonb language plpgsql security definer set search_path='' as $$
declare zone text;day_start timestamptz;day_end timestamptz;step integer;
begin
 perform public.admin_access(p_actor,p_clinic,array['CLINIC_ADMIN','RECEPTIONIST']);
 select timezone into zone from public.clinics where id=p_clinic;if not found then raise exception 'NOT_FOUND';end if;
 day_start=p_day::timestamp at time zone zone;day_end=(p_day+1)::timestamp at time zone zone;
 select coalesce((configuration->'booking'->>'slot_step_minutes')::integer,15) into step from public.clinic_settings where clinic_id=p_clinic;
 return jsonb_build_object('day',p_day,'timezone',zone,'step',coalesce(step,15),'doctors',(
  select coalesce(jsonb_agg(entry order by sort_order,doctor_id),'[]') from (
   select dc.sort_order,d.id doctor_id,jsonb_build_object(
    'id',d.id,'name',coalesce(dc.name_override,d.name),
    'shifts',(select coalesce(jsonb_agg(jsonb_build_object('start',to_char(sc.starts_at,'HH24:MI'),'end',to_char(sc.ends_at,'HH24:MI'),'breaks',sc.breaks) order by sc.starts_at),'[]') from public.doctor_schedules sc where sc.clinic_id=p_clinic and sc.doctor_id=d.id and sc.weekday=extract(dow from p_day)::integer),
    'exceptions',(select coalesce(jsonb_agg(jsonb_build_object('starts_at',ex.starts_at,'ends_at',ex.ends_at,'available',ex.available) order by ex.starts_at),'[]') from public.schedule_exceptions ex where ex.clinic_id=p_clinic and ex.doctor_id=d.id and tstzrange(ex.starts_at,ex.ends_at,'[)')&&tstzrange(day_start,day_end,'[)')),
    'appointments',(select coalesce(jsonb_agg(jsonb_build_object('id',a.id,'starts_at',a.starts_at,'ends_at',a.ends_at,'status',a.status,'attendance_status',a.attendance_status,'patient_name',a.patient_name,'service_name',a.service_name) order by a.starts_at),'[]') from public.admin_appointments a where a.clinic_id=p_clinic and a.doctor_id=d.id and a.status<>'cancelled' and tstzrange(a.starts_at,a.ends_at,'[)')&&tstzrange(day_start,day_end,'[)'))
   ) entry
   from public.doctor_clinics dc join public.doctors d on d.id=dc.doctor_id where dc.clinic_id=p_clinic and dc.active
  ) x));
end$$;

revoke all on function public.booking_override_valid(uuid,uuid,uuid,timestamptz),public.admin_day_board(uuid,uuid,date) from public,anon,authenticated;
grant execute on function public.admin_day_board(uuid,uuid,date) to service_role;
notify pgrst,'reload schema';

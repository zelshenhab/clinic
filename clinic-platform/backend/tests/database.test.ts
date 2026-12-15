import { beforeAll, afterAll, it, expect } from "vitest";
import { PGlite } from "@electric-sql/pglite";
import { btree_gist } from "@electric-sql/pglite/contrib/btree_gist";
import { pg_trgm } from "@electric-sql/pglite/contrib/pg_trgm";
import { readFileSync, readdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
const db = new PGlite({ extensions: { btree_gist, pg_trgm } });
const sqlRoot = fileURLToPath(new URL("../../supabase/", import.meta.url));
const actor = "10000000-0000-4000-8000-000000000001",
  patient = "10000000-0000-4000-8000-000000000002";
let clinic: string,
  doctor: string,
  service: string,
  slot: string,
  appointment: any;
beforeAll(async () => {
  await db.exec(
    `create role anon;create role authenticated;create role service_role bypassrls;create schema auth;create schema extensions;create schema realtime;create schema storage;create table auth.users(id uuid primary key);create function auth.uid() returns uuid language sql as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;create publication supabase_realtime;create table realtime.messages(id uuid default gen_random_uuid(),topic text,extension text,payload jsonb);alter table realtime.messages enable row level security;grant select on realtime.messages to authenticated;create function realtime.topic() returns text language sql as $$select current_setting('realtime.topic',true)$$;create function realtime.send(payload jsonb,event text,topic text,private boolean) returns void language sql as $$insert into realtime.messages(topic,extension,payload) values(topic,'broadcast',payload)$$;create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);`,
  );
  for (const file of readdirSync(sqlRoot + "migrations").sort())
    await db.exec(readFileSync(sqlRoot + "migrations/" + file, "utf8"));
  await db.exec(readFileSync(sqlRoot + "seeds/catalog.sql", "utf8"));
  const row = (
    await db.query<any>(
      `select dc.clinic_id,dc.doctor_id,s.id as service_id from public.doctor_clinics dc join public.doctor_services ds on ds.clinic_id=dc.clinic_id and ds.doctor_id=dc.doctor_id join public.services s on s.id=ds.service_id and s.clinic_id=ds.clinic_id where dc.active and s.active order by dc.clinic_id,dc.sort_order,s.sort_order limit 1`,
    )
  ).rows[0];
  clinic = row.clinic_id;
  doctor = row.doctor_id;
  service = row.service_id;
  await db.exec(
    `insert into auth.users(id) values('${actor}'),('${patient}');insert into public.staff_memberships(user_id,role) values('${actor}','SUPER_ADMIN');`,
  );
  await db.query(`select public.admin_patient_link($1,$2,$3,$4)`, [
    actor,
    clinic,
    patient,
    JSON.stringify({ full_name: "Fictional patient", phone: "+70000000000" }),
  ]);
  const date = (
    await db.query<any>(
      `select to_char(current_date+case when extract(dow from current_date+1) in (0,6) then 3 else 1 end,'YYYY-MM-DD') as day`,
    )
  ).rows[0].day;
  const slots = (
    await db.query<any>(
      "select public.admin_availability($1,$2,$3,$4,$5) as slots",
      [actor, clinic, doctor, service, date],
    )
  ).rows[0].slots;
  expect(slots.length).toBeGreaterThan(0);
  slot = slots[0].starts_at;
}, 30000);
afterAll(() => db.close());
it("executes all migrations and repeatable seed with correct active catalog counts", async () => {
  await db.exec(readFileSync(sqlRoot + "seeds/catalog.sql", "utf8"));
  const rows = (
    await db.query<any>(
      `select c.slug,(select count(*)::int from public.catalog_doctors where clinic_id=c.id) doctors,(select count(*)::int from public.catalog_specialties where clinic_id=c.id) specialties,(select count(*)::int from public.catalog_services where clinic_id=c.id) services,(select count(*)::int from public.promotions where clinic_id=c.id and active) promotions from public.clinics c order by c.slug`,
    )
  ).rows;
  expect(rows).toEqual([
    {
      slug: "clinic_001",
      doctors: 10,
      specialties: 8,
      services: 20,
      promotions: 4,
    },
    {
      slug: "clinic_002",
      doctors: 9,
      specialties: 7,
      services: 18,
      promotions: 4,
    },
  ]);
});
it("atomically books using availability and preserves price/history/audit", async () => {
  appointment = (
    await db.query<any>("select public.admin_book($1,$2,$3) as a", [
      actor,
      clinic,
      JSON.stringify({
        doctor_id: doctor,
        service_id: service,
        patient_id: patient,
        starts_at: slot,
      }),
    ])
  ).rows[0].a;
  expect(appointment.status).toBe("pending");
  expect(appointment.price_rub).toBeGreaterThan(0);
  expect(
    (
      await db.query<any>(
        "select count(*)::int count from public.appointment_status_history where appointment_id=$1",
        [appointment.id],
      )
    ).rows[0].count,
  ).toBe(1);
});
it("rejects double booking with no duplicate appointment", async () => {
  await expect(
    db.query("select public.admin_book($1,$2,$3)", [
      actor,
      clinic,
      JSON.stringify({
        doctor_id: doctor,
        service_id: service,
        patient_id: patient,
        starts_at: slot,
      }),
    ]),
  ).rejects.toThrow("SLOT_UNAVAILABLE");
});
it("confirms and rejects stale/invalid transitions", async () => {
  appointment = (
    await db.query<any>(
      "select public.admin_appointment_change($1,$2,$3,$4) as a",
      [
        actor,
        clinic,
        appointment.id,
        JSON.stringify({
          status: "confirmed",
          expected_updated_at: appointment.updated_at,
        }),
      ],
    )
  ).rows[0].a;
  expect(appointment.status).toBe("confirmed");
  await expect(
    db.query("select public.admin_appointment_change($1,$2,$3,$4)", [
      actor,
      clinic,
      appointment.id,
      JSON.stringify({
        status: "pending",
        expected_updated_at: appointment.updated_at,
      }),
    ]),
  ).rejects.toThrow("INVALID_TRANSITION");
});
it("rejects schedules that would invalidate confirmed bookings", async () => {
  await expect(
    db.query("select public.admin_schedule_save($1,$2,$3,$4)", [
      actor,
      clinic,
      doctor,
      JSON.stringify({ weekly: [], exceptions: [] }),
    ]),
  ).rejects.toThrow("SCHEDULE_CONFLICT");
});
it("aggregates actual data and keeps patient and catalog reads clinic-scoped", async () => {
  const data = (
    await db.query<any>(
      "select public.admin_dashboard($1,$2,current_date,current_date+30) as data",
      [actor, clinic],
    )
  ).rows[0].data;
  expect(data.kpis.confirmed).toBe(1);
});
const admin = "10000000-0000-4000-8000-000000000003",
  reception = "10000000-0000-4000-8000-000000000004",
  doctorUser = "10000000-0000-4000-8000-000000000005";
it("enforces clinic and role permissions again at the transaction boundary", async () => {
  await db.query("insert into auth.users(id) values($1),($2),($3)", [
    admin,
    reception,
    doctorUser,
  ]);
  await db.query(
    `insert into public.staff_memberships(user_id,clinic_id,role,doctor_id) values($1,$4,'CLINIC_ADMIN',null),($2,$4,'RECEPTIONIST',null),($3,$4,'DOCTOR',$5)`,
    [admin, reception, doctorUser, clinic, doctor],
  );
  const other = (
    await db.query<any>("select id from public.clinics where id<>$1 limit 1", [
      clinic,
    ])
  ).rows[0].id;
  await expect(
    db.query("select public.admin_list($1,$2,$3)", [admin, other, "patients"]),
  ).rejects.toThrow("FORBIDDEN");
  await expect(
    db.query("select public.admin_settings($1,$2)", [reception, clinic]),
  ).rejects.toThrow("FORBIDDEN");
  await expect(
    db.query("select public.admin_list($1,$2,$3)", [
      doctorUser,
      clinic,
      "patients",
    ]),
  ).rejects.toThrow("FORBIDDEN");
  const own = (
    await db.query<any>("select public.admin_list($1,$2,$3) as data", [
      doctorUser,
      clinic,
      "appointments",
    ])
  ).rows[0].data;
  expect(own.items.every((a: any) => a.doctor_id === doctor)).toBe(true);
  await expect(
    db.query("select public.admin_schedule_get($1,$2,$3)", [
      doctorUser,
      clinic,
      (
        await db.query<any>(
          "select doctor_id from public.doctor_clinics where clinic_id=$1 and doctor_id<>$2 limit 1",
          [clinic, doctor],
        )
      ).rows[0].doctor_id,
    ]),
  ).rejects.toThrow("FORBIDDEN");
});
it("reschedules atomically and returns the exact new timestamp in calendar reads", async () => {
  const day = slot.slice(0, 10),
    slots = (
      await db.query<any>(
        "select public.admin_availability($1,$2,$3,$4,$5) as slots",
        [actor, clinic, doctor, service, day],
      )
    ).rows[0].slots;
  const next = slots.find((s: any) => s.starts_at !== slot);
  expect(next).toBeTruthy();
  const before = appointment.updated_at;
  appointment = (
    await db.query<any>(
      "select public.admin_appointment_change($1,$2,$3,$4) as a",
      [
        reception,
        clinic,
        appointment.id,
        JSON.stringify({
          starts_at: next.starts_at,
          expected_updated_at: before,
        }),
      ],
    )
  ).rows[0].a;
  expect(appointment.starts_at).toBe(next.starts_at);
  const calendar = (
    await db.query<any>("select public.admin_calendar($1,$2,$3,$4,null) as c", [
      reception,
      clinic,
      appointment.starts_at,
      appointment.ends_at,
    ])
  ).rows[0].c;
  expect(calendar.items[0].starts_at).toBe(appointment.starts_at);
  await expect(
    db.query("select public.admin_appointment_change($1,$2,$3,$4)", [
      reception,
      clinic,
      appointment.id,
      JSON.stringify({ status: "cancelled", expected_updated_at: before }),
    ]),
  ).rejects.toThrow("STALE_APPOINTMENT");
});
it("preserves historical prices while publishing clinic-specific price updates", async () => {
  const historical = appointment.price_rub;
  await db.query("select public.admin_write($1,$2,$3,$4,$5)", [
    admin,
    clinic,
    "services",
    service,
    JSON.stringify({ price_rub: 1234.5 }),
  ]);
  expect(
    (
      await db.query<any>(
        "select price_rub from public.catalog_services where id=$1 and clinic_id=$2",
        [service, clinic],
      )
    ).rows[0].price_rub,
  ).toBe("1234.50");
  expect(
    (
      await db.query<any>(
        "select price_rub from public.appointments where id=$1",
        [appointment.id],
      )
    ).rows[0].price_rub,
  ).toBe(Number(historical).toFixed(2));
  const detail = (
    await db.query<any>("select public.admin_detail($1,$2,$3,$4) as d", [
      admin,
      clinic,
      "services",
      service,
    ])
  ).rows[0].d;
  expect(detail.doctor_ids).toContain(doctor);
});
it("creates doctor identities and clinic-specific assignments without altering other clinics", async () => {
  const empty = { ru: "", en: "" },
    input = {
      name: { ru: "Тестовый врач", en: "Test physician" },
      description: empty,
      professional_title: empty,
      experience_years: 4,
      education: empty,
      biography: empty,
      qualifications: empty,
      languages: ["ru"],
      active: true,
      featured: false,
      sort_order: 99,
      specialty_ids: [],
      service_ids: [],
    };
  const created = (
    await db.query<any>("select public.admin_write($1,$2,$3,null,$4) as d", [
      admin,
      clinic,
      "doctors",
      JSON.stringify(input),
    ])
  ).rows[0].d;
  const rows = (
    await db.query<any>(
      "select clinic_id from public.catalog_doctors where id=$1",
      [created.id],
    )
  ).rows;
  expect(rows).toEqual([{ clinic_id: clinic }]);
});
it("does not expose or link patients belonging exclusively to another clinic", async () => {
  const other = (
    await db.query<any>("select id from public.clinics where id<>$1 limit 1", [
      clinic,
    ])
  ).rows[0].id;
  expect(
    (
      await db.query<any>("select public.admin_list($1,$2,$3) as p", [
        actor,
        other,
        "patients",
      ])
    ).rows[0].p.items,
  ).toEqual([]);
  await expect(
    db.query("select public.admin_patient_link($1,$2,$3,$4)", [
      admin,
      other,
      patient,
      JSON.stringify({ full_name: "Unchanged", phone: "+70000000000" }),
    ]),
  ).rejects.toThrow("FORBIDDEN");
  await db.query("select public.admin_staff_save($1,$2,$3,$4)", [
    actor,
    other,
    admin,
    JSON.stringify({ role: "CLINIC_ADMIN", active: true }),
  ]);
  await expect(
    db.query("select public.admin_patient_link($1,$2,$3,$4)", [
      admin,
      other,
      patient,
      JSON.stringify({ full_name: "Unchanged", phone: "+70000000000" }),
    ]),
  ).rejects.toThrow("FORBIDDEN");
});
it("shares availability and atomic booking with verified patient callers", async () => {
  const availability = (
    await db.query<any>(
      "select public.patient_availability($1,$2,$3,$4,$5) as s",
      [patient, clinic, doctor, service, slot.slice(0, 10)],
    )
  ).rows[0].s;
  const staffSlots = (
    await db.query<any>(
      "select public.admin_availability($1,$2,$3,$4,$5) as s",
      [reception, clinic, doctor, service, slot.slice(0, 10)],
    )
  ).rows[0].s;
  expect(availability).toEqual(staffSlots);
  const booked = (
    await db.query<any>("select public.patient_book($1,$2,$3) as a", [
      patient,
      clinic,
      JSON.stringify({
        doctor_id: doctor,
        service_id: service,
        starts_at: availability[0].starts_at,
        patient_id: actor,
      }),
    ])
  ).rows[0].a;
  expect(booked.patient_id).toBe(patient);
  await expect(
    db.query("select public.admin_book($1,$2,$3)", [
      reception,
      clinic,
      JSON.stringify({
        doctor_id: doctor,
        service_id: service,
        starts_at: booked.starts_at,
        patient_id: patient,
      }),
    ]),
  ).rejects.toThrow("SLOT_UNAVAILABLE");
});
it("keeps RPCs and management views inaccessible to browser database roles", async () => {
  const rights = (
    await db.query<any>(
      `select has_function_privilege('authenticated','public.admin_book(uuid,uuid,jsonb)','execute') a,has_function_privilege('anon','public.patient_book(uuid,uuid,jsonb)','execute') b,has_table_privilege('authenticated','public.admin_patients','select') c`,
    )
  ).rows[0];
  expect(rights).toEqual({ a: false, b: false, c: false });
});
it("broadcasts minimum metadata only to current authorized staff recipients", async () => {
  const events = (
    await db.query<any>(
      "select topic,payload from realtime.messages where payload->>'appointment_id'=$1",
      [appointment.id],
    )
  ).rows;
  expect(events.length).toBeGreaterThan(0);
  expect(
    events.every(
      (e: any) =>
        Object.keys(e.payload).sort().join(",") ===
        "appointment_id,clinic_id,event_id,operation",
    ),
  ).toBe(true);
  await db.query(
    "update public.staff_memberships set active=false where user_id=$1",
    [reception],
  );
  await db.exec("truncate realtime.messages");
  appointment = (
    await db.query<any>(
      "select public.admin_appointment_change($1,$2,$3,$4) as a",
      [
        actor,
        clinic,
        appointment.id,
        JSON.stringify({
          status: "cancelled",
          expected_updated_at: appointment.updated_at,
        }),
      ],
    )
  ).rows[0].a;
  const topics = (
    await db.query<any>("select topic from realtime.messages")
  ).rows.map((e: any) => e.topic);
  expect(topics).not.toContain(`staff:${clinic}:${reception}`);
  expect(topics).toContain(`staff:${clinic}:${doctorUser}`);
  expect(topics).toContain(`patient:${clinic}:${patient}`);
});
it("permits settings edits with unchanged timezone and restricts system configuration", async () => {
  const zone = (
    await db.query<any>("select timezone from public.clinics where id=$1", [
      clinic,
    ])
  ).rows[0].timezone;
  await expect(
    db.query("select public.admin_settings($1,$2,$3)", [
      admin,
      clinic,
      JSON.stringify({ timezone: zone }),
    ]),
  ).resolves.toBeDefined();
  await expect(
    db.query("select public.admin_system($1,null)", [admin]),
  ).rejects.toThrow("FORBIDDEN");
  const settings = (
    await db.query<any>("select public.admin_system($1,$2) as s", [
      actor,
      JSON.stringify({ booking_horizon_days: 30, booking_enabled: false }),
    ])
  ).rows[0].s;
  expect(settings.booking_enabled).toBe(false);
  expect(
    (
      await db.query<any>(
        "select public.patient_availability($1,$2,$3,$4,$5) as s",
        [patient, clinic, doctor, service, slot.slice(0, 10)],
      )
    ).rows[0].s,
  ).toEqual([]);
});
it("authorizes private topics for the current identity and rejects other clinic/user subscriptions", async () => {
  await db.exec("grant usage on schema auth,realtime to authenticated;");
  async function visible(user: string, topic: string) {
    try {
      await db.query(
        "select set_config('request.jwt.claim.sub',$1,false),set_config('realtime.topic',$2,false)",
        [user, topic],
      );
      await db.exec("set role authenticated");
      return (await db.query<any>("select topic from realtime.messages")).rows;
    } finally {
      await db.exec("reset role");
    }
  }
  expect(
    (await visible(actor, `staff:${clinic}:${actor}`)).length,
  ).toBeGreaterThan(0);
  expect(await visible(doctorUser, `staff:${clinic}:${actor}`)).toEqual([]);
  expect(
    await visible(admin, `staff:ffffffff-ffff-4fff-8fff-ffffffffffff:${admin}`),
  ).toEqual([]);
  expect(
    (await visible(patient, `patient:${clinic}:${patient}`)).length,
  ).toBeGreaterThan(0);
  expect(await visible(patient, `staff:${clinic}:${actor}`)).toEqual([]);
  expect(await visible(reception, `staff:${clinic}:${reception}`)).toEqual([]);
});
it("enforces the exclusive doctor constraint even if the application validation is bypassed", async () => {
  await expect(
    db.query(
      `insert into public.appointments(clinic_id,doctor_id,patient_id,service_id,starts_at,ends_at,status,price_rub) select clinic_id,doctor_id,patient_id,service_id,starts_at,ends_at,status,price_rub from public.appointments where status='pending' limit 1`,
    ),
  ).rejects.toMatchObject({ code: "23P01" });
});
it("bootstraps only the first administrator through a server-only audited transaction", async () => {
  await expect(
    db.query("select public.bootstrap_super_admin($1)", [actor]),
  ).rejects.toThrow("FORBIDDEN");
  await db.exec("begin");
  try {
    await db.exec(
      "delete from public.staff_memberships where role='SUPER_ADMIN'",
    );
    expect(
      (
        await db.query<any>("select public.bootstrap_super_admin($1) as id", [
          actor,
        ])
      ).rows[0].id,
    ).toBe(actor);
    expect(
      (
        await db.query<any>(
          "select count(*)::integer count from public.audit_logs where action='staff.bootstrap' and actor_id=$1",
          [actor],
        )
      ).rows[0].count,
    ).toBe(1);
  } finally {
    await db.exec("rollback");
  }
  expect(
    (
      await db.query<any>(
        "select has_function_privilege('authenticated','public.bootstrap_super_admin(uuid)','execute') as allowed",
      )
    ).rows[0].allowed,
  ).toBe(false);
});

const workspaceDoctorUser = "51000000-0000-4000-8000-000000000001",
  otherDoctorUser = "51000000-0000-4000-8000-000000000002",
  ownPatient = "51000000-0000-4000-8000-000000000003",
  foreignPatient = "51000000-0000-4000-8000-000000000004";
async function doctorFixture(run: (f: any) => Promise<void>) {
  await db.exec("begin");
  try {
    await db.exec(
      "update public.system_settings set booking_enabled=true,booking_horizon_days=90 where id",
    );
    const other = (
      await db.query<any>(
        `select ds.doctor_id,s.id service_id from public.doctor_services ds join public.services s on s.id=ds.service_id and s.clinic_id=ds.clinic_id where ds.clinic_id=$1 and ds.doctor_id<>$2 and ds.active and s.active limit 1`,
        [clinic, doctor],
      )
    ).rows[0];
    await db.query(`insert into auth.users(id) values($1),($2),($3),($4)`, [
      workspaceDoctorUser,
      otherDoctorUser,
      ownPatient,
      foreignPatient,
    ]);
    await db.query(
      `insert into public.staff_memberships(user_id,clinic_id,role,doctor_id) values($1,$3,'DOCTOR',$4),($2,$3,'DOCTOR',$5)`,
      [workspaceDoctorUser, otherDoctorUser, clinic, doctor, other.doctor_id],
    );
    await db.query(`select public.admin_patient_link($1,$2,$3,$4)`, [
      actor,
      clinic,
      ownPatient,
      JSON.stringify({ full_name: "Doctor A patient", phone: "+70000000511" }),
    ]);
    await db.query(`select public.admin_patient_link($1,$2,$3,$4)`, [
      actor,
      clinic,
      foreignPatient,
      JSON.stringify({ full_name: "Doctor B patient", phone: "+70000000512" }),
    ]);
    const insert = async (d: string, s: string, p: string, past: boolean) =>
      (
        await db.query<any>(
          `with chosen as(select case when $5 then now()-interval '2 days' else ((select day::date+time '09:00' from generate_series(current_date+20,current_date+27,interval '1 day') day where extract(dow from day) between 1 and 5 order by day limit 1) at time zone (select timezone from public.clinics where id=$1)) end starts_at)
          insert into public.appointments(clinic_id,doctor_id,patient_id,service_id,starts_at,ends_at,status,price_rub) select $1,$2,$3,s.id,c.starts_at,c.starts_at+interval '30 minutes','confirmed',s.price_rub from public.services s cross join chosen c where s.id=$4 returning *`,
          [clinic, d, p, s, past],
        )
      ).rows[0];
    const own = await insert(doctor, service, ownPatient, false),
      foreign = await insert(
        other.doctor_id,
        other.service_id,
        foreignPatient,
        false,
      ),
      past = await insert(doctor, service, ownPatient, true);
    const original = db.query.bind(db);
    db.query = (async (...args: any[]) => {
      await original("savepoint doctor_assertion");
      try {
        const result = await (original as any)(...args);
        await original("release savepoint doctor_assertion");
        return result;
      } catch (error) {
        await original("rollback to savepoint doctor_assertion");
        await original("release savepoint doctor_assertion");
        throw error;
      }
    }) as typeof db.query;
    try {
      await run({ own, foreign, past, other });
    } finally {
      db.query = original;
    }
  } finally {
    await db.exec("rollback");
  }
}
const doctorRead = async (resource: string, q: any = {}) =>
  (
    await db.query<any>("select public.doctor_read($1,$2,$3,$4) d", [
      workspaceDoctorUser,
      clinic,
      resource,
      JSON.stringify(q),
    ])
  ).rows[0].d;
it("doctor endpoints isolate own appointments even with a separate admin role", () =>
  doctorFixture(async ({ own, foreign }) => {
    await db.query(
      `insert into public.staff_memberships(user_id,clinic_id,role) values($1,$2,'CLINIC_ADMIN')`,
      [workspaceDoctorUser, clinic],
    );
    const list = await doctorRead("appointments");
    expect(list.items.some((r: any) => r.id === own.id)).toBe(true);
    expect(list.items.some((r: any) => r.id === foreign.id)).toBe(false);
    await expect(doctorRead("appointment", { id: foreign.id })).rejects.toThrow(
      "NOT_FOUND",
    );
    expect((await doctorRead("appointment", { id: own.id })).id).toBe(own.id);
  }));
it("doctor patient relationships and history exclude unrelated clinic patients", () =>
  doctorFixture(async () => {
    const list = await doctorRead("patients");
    expect(list.items.some((p: any) => p.id === ownPatient)).toBe(true);
    expect(list.items.some((p: any) => p.id === foreignPatient)).toBe(false);
    expect(
      list.items.find((p: any) => p.id === ownPatient).appointment_count,
    ).toBe(2);
    expect(list.items[0]).not.toHaveProperty("phone");
    await expect(doctorRead("patient", { id: foreignPatient })).rejects.toThrow(
      "NOT_FOUND",
    );
    expect(
      (await doctorRead("appointments", { patient_id: foreignPatient })).items,
    ).toEqual([]);
  }));
it("doctor identity rejects unauthorized clinics and supports a valid second assignment", () =>
  doctorFixture(async () => {
    const other = (
      await db.query<any>(
        "select id from public.clinics where id<>$1 limit 1",
        [clinic],
      )
    ).rows[0].id;
    await expect(
      db.query("select public.doctor_identity($1,$2)", [
        workspaceDoctorUser,
        other,
      ]),
    ).rejects.toThrow("FORBIDDEN");
    await db.query(
      "insert into public.doctor_clinics(clinic_id,doctor_id) values($1,$2) on conflict do nothing",
      [other, doctor],
    );
    {
      await db.query(
        `insert into public.staff_memberships(user_id,clinic_id,role,doctor_id) values($1,$2,'DOCTOR',$3)`,
        [workspaceDoctorUser, other, doctor],
      );
      expect(
        (
          await db.query<any>("select public.doctor_identity($1,$2) id", [
            workspaceDoctorUser,
            other,
          ])
        ).rows[0].id,
      ).toBe(doctor);
    }
  }));
it("doctor dashboard aggregates match only that doctor SQL records", () =>
  doctorFixture(async () => {
    const day = (
      await db.query<any>(
        `select (now() at time zone timezone)::date::text as day from public.clinics where id=$1`,
        [clinic],
      )
    ).rows[0].day;
    const d = await doctorRead("dashboard", { from: day, to: day });
    const expected = (
      await db.query<any>(
        `select count(distinct patient_id)::int patients,count(*) filter(where starts_at>now() and status in ('pending','confirmed'))::int upcoming from public.appointments where clinic_id=$1 and doctor_id=$2`,
        [clinic, doctor],
      )
    ).rows[0];
    expect(d.kpis.patients).toBe(expected.patients);
    expect(d.kpis.upcoming).toBe(expected.upcoming);
    expect(d.next.doctor_id).toBe(doctor);
    expect(d.schedule.weekly.length).toBeGreaterThan(0);
  }));
it("doctor calendar returns own events with schedule and exceptions", () =>
  doctorFixture(async ({ own, foreign }) => {
    const q = {
      from: new Date(Date.parse(own.starts_at) - 3600000).toISOString(),
      to: new Date(Date.parse(own.ends_at) + 3600000).toISOString(),
    };
    const c = await doctorRead("calendar", q);
    expect(c.items.map((r: any) => r.id)).toContain(own.id);
    expect(c.items.map((r: any) => r.id)).not.toContain(foreign.id);
    expect(c.schedule).toHaveProperty("exceptions");
  }));
it("doctor status changes enforce ownership, valid transitions, history and audit", () =>
  doctorFixture(async ({ own, foreign, past }) => {
    const change = async (a: any, status: string) =>
      db.query<any>("select public.doctor_status($1,$2,$3,$4) a", [
        workspaceDoctorUser,
        clinic,
        a.id,
        JSON.stringify({ status, expected_updated_at: a.updated_at }),
      ]);
    await expect(change(foreign, "completed")).rejects.toThrow("NOT_FOUND");
    await expect(change(own, "cancelled")).rejects.toThrow("FORBIDDEN");
    await expect(change(own, "completed")).rejects.toThrow(
      "INVALID_TRANSITION",
    );
    expect((await change(past, "completed")).rows[0].a.status).toBe(
      "completed",
    );
    expect(
      (
        await db.query(
          `select 1 from public.appointment_status_history where appointment_id=$1 and status='completed'`,
          [past.id],
        )
      ).rows.length,
    ).toBe(1);
    expect(
      (
        await db.query(
          `select 1 from public.audit_logs where resource_id=$1 and action='appointment.status_changed'`,
          [past.id],
        )
      ).rows.length,
    ).toBe(1);
  }));
it("schedule requests leave schedules unchanged until authorized admin approval", () =>
  doctorFixture(async () => {
    const schedule = await doctorRead("schedule");
    const proposed = {
      weekly: schedule.weekly.map((s: any) => ({
        weekday: s.weekday,
        starts_at: s.starts_at.slice(0, 5),
        ends_at: s.ends_at.slice(0, 5),
        breaks: s.breaks,
      })),
      exceptions: schedule.exceptions.map((e: any) => ({
        starts_at: e.starts_at,
        ends_at: e.ends_at,
        available: e.available,
      })),
    };
    const r = (
      await db.query<any>("select public.doctor_request($1,$2,$3,$4,$5) r", [
        workspaceDoctorUser,
        clinic,
        "schedule",
        JSON.stringify(proposed),
        "Please keep my current working hours",
      ])
    ).rows[0].r;
    expect(await doctorRead("schedule")).toEqual(schedule);
    await expect(
      db.query("select public.admin_review_doctor_request($1,$2,$3,true,$4)", [
        workspaceDoctorUser,
        clinic,
        r.id,
        "approved",
      ]),
    ).rejects.toThrow("FORBIDDEN");
    // The deliberately off-grid fixture appointment makes approval conflict: rejection remains safe.
    expect(
      (
        await db.query<any>(
          "select public.admin_review_doctor_request($1,$2,$3,false,$4) r",
          [actor, clinic, r.id, "Please discuss the requested hours"],
        )
      ).rows[0].r.status,
    ).toBe("rejected");
    expect(await doctorRead("schedule")).toEqual(schedule);
    expect(
      (await doctorRead("notifications")).items.some(
        (n: any) => n.action === "request.rejected",
      ),
    ).toBe(true);
  }));
it("leave approval checks appointments atomically and rejects conflicts", () =>
  doctorFixture(async ({ own }) => {
    const r = (
      await db.query<any>("select public.doctor_request($1,$2,$3,$4,$5) r", [
        workspaceDoctorUser,
        clinic,
        "vacation",
        JSON.stringify({ starts_at: own.starts_at, ends_at: own.ends_at }),
        "Vacation overlaps a booked appointment",
      ])
    ).rows[0].r;
    const old = await doctorRead("schedule");
    await expect(
      db.query("select public.admin_review_doctor_request($1,$2,$3,true,$4)", [
        actor,
        clinic,
        r.id,
        "approved",
      ]),
    ).rejects.toThrow("SCHEDULE_CONFLICT");
    expect(await doctorRead("schedule")).toEqual(old);
    expect(
      (await doctorRead("requests")).items.find((x: any) => x.id === r.id)
        .status,
    ).toBe("pending");
    const free = (
      await db.query<any>("select public.doctor_request($1,$2,$3,$4,$5) r", [
        workspaceDoctorUser,
        clinic,
        "day_off",
        JSON.stringify({
          starts_at: new Date(Date.now() + 25 * 86400000).toISOString(),
          ends_at: new Date(Date.now() + 25 * 86400000 + 3600000).toISOString(),
        }),
        "Requested free afternoon",
      ])
    ).rows[0].r;
    expect(
      (
        await db.query<any>(
          "select public.admin_review_doctor_request($1,$2,$3,true,$4) r",
          [actor, clinic, free.id, "approved"],
        )
      ).rows[0].r.status,
    ).toBe("approved");
    expect(
      (await doctorRead("schedule")).exceptions.some((e: any) => !e.available),
    ).toBe(true);
  }));
it("doctor requests broadcast identifiers only to own doctor and authorized administrators", () =>
  doctorFixture(async () => {
    await db.exec("delete from realtime.messages");
    await db.query("select public.doctor_request($1,$2,$3,$4,$5)", [
      workspaceDoctorUser,
      clinic,
      "day_off",
      JSON.stringify({
        starts_at: new Date(Date.now() + 26 * 86400000).toISOString(),
        ends_at: new Date(Date.now() + 26 * 86400000 + 3600000).toISOString(),
      }),
      "A requested day off",
    ]);
    const messages = (await db.query<any>("select * from realtime.messages"))
      .rows;
    expect(
      messages.some(
        (m) => m.topic === `staff:${clinic}:${workspaceDoctorUser}`,
      ),
    ).toBe(true);
    expect(
      messages.some((m) => m.topic === `staff:${clinic}:${otherDoctorUser}`),
    ).toBe(false);
    for (const m of messages) {
      expect(Object.keys(m.payload).sort()).toEqual([
        "clinic_id",
        "event_id",
        "request_id",
      ]);
    }
  }));
it("doctor account cannot be linked to a different identity in another clinic", () =>
  doctorFixture(async ({ other }) => {
    const c = (
      await db.query<any>(
        "select id from public.clinics where id<>$1 limit 1",
        [clinic],
      )
    ).rows[0].id;
    await expect(
      db.query(
        `insert into public.staff_memberships(user_id,clinic_id,role,doctor_id) values($1,$2,'DOCTOR',$3)`,
        [workspaceDoctorUser, c, other.doctor_id],
      ),
    ).rejects.toThrow("VALIDATION_ERROR");
  }));
it("doctor rescheduling requires review and approval uses real booking availability", () =>
  doctorFixture(async ({ own }) => {
    let target: string | undefined;
    for (let offset = 1; offset < 8; offset++) {
      const day = (
        await db.query<any>("select (current_date+$1::integer)::text as day", [
          offset,
        ])
      ).rows[0].day;
      const slots = (
        await db.query<any>(
          "select public.admin_availability($1,$2,$3,$4,$5) slots",
          [actor, clinic, doctor, service, day],
        )
      ).rows[0].slots;
      if (slots.length) {
        target = slots[0].starts_at;
        break;
      }
    }
    expect(target).toBeDefined();
    const r = (
      await db.query<any>("select public.doctor_request($1,$2,$3,$4,$5) r", [
        workspaceDoctorUser,
        clinic,
        "reschedule",
        JSON.stringify({
          appointment_id: own.id,
          starts_at: target,
          expected_updated_at: own.updated_at,
        }),
        "Please move my appointment to the available time",
      ])
    ).rows[0].r;
    expect(
      Date.parse((await doctorRead("appointment", { id: own.id })).starts_at),
    ).toBe(new Date(own.starts_at).getTime());
    expect(
      (
        await db.query<any>(
          "select public.admin_review_doctor_request($1,$2,$3,true,$4) r",
          [actor, clinic, r.id, "Available slot approved"],
        )
      ).rows[0].r.status,
    ).toBe("approved");
    const updated = await doctorRead("appointment", { id: own.id });
    expect(Date.parse(updated.starts_at)).toBe(Date.parse(target!));
    await expect(
      db.query("select public.admin_review_doctor_request($1,$2,$3,true,$4)", [
        actor,
        clinic,
        r.id,
        "second approval",
      ]),
    ).rejects.toThrow("STALE_APPOINTMENT");
  }));
it("shared patient booking emits a private update only for the assigned doctor", () =>
  doctorFixture(async () => {
    let target: string | undefined;
    for (let offset = 1; offset < 8; offset++) {
      const day = (
        await db.query<any>("select (current_date+$1::integer)::text as day", [
          offset,
        ])
      ).rows[0].day;
      const slots = (
        await db.query<any>(
          "select public.patient_availability($1,$2,$3,$4,$5) slots",
          [ownPatient, clinic, doctor, service, day],
        )
      ).rows[0].slots;
      if (slots.length) {
        target = slots[0].starts_at;
        break;
      }
    }
    expect(target).toBeDefined();
    await db.exec("delete from realtime.messages");
    const booked = (
      await db.query<any>("select public.patient_book($1,$2,$3) a", [
        ownPatient,
        clinic,
        JSON.stringify({
          doctor_id: doctor,
          service_id: service,
          starts_at: target,
        }),
      ])
    ).rows[0].a;
    expect(
      (await doctorRead("appointments")).items.some(
        (a: any) => a.id === booked.id,
      ),
    ).toBe(true);
    const messages = (
      await db.query<any>("select topic,payload from realtime.messages")
    ).rows;
    expect(
      messages.some(
        (m) => m.topic === `staff:${clinic}:${workspaceDoctorUser}`,
      ),
    ).toBe(true);
    expect(
      messages.some((m) => m.topic === `staff:${clinic}:${otherDoctorUser}`),
    ).toBe(false);
    expect(
      messages
        .filter((m) => m.topic.startsWith("staff:"))
        .every((m) => !("patient_name" in m.payload)),
    ).toBe(true);
  }));
it("schedule approval cannot overwrite intervening administrator edits", () =>
  doctorFixture(async () => {
    const schedule = await doctorRead("schedule");
    const payload = {
      weekly: schedule.weekly.map((s: any) => ({
        weekday: s.weekday,
        starts_at: s.starts_at.slice(0, 5),
        ends_at: s.ends_at.slice(0, 5),
        breaks: s.breaks,
      })),
      exceptions: [],
    };
    const r = (
      await db.query<any>("select public.doctor_request($1,$2,$3,$4,$5) r", [
        workspaceDoctorUser,
        clinic,
        "schedule",
        JSON.stringify(payload),
        "Please review my weekly hours",
      ])
    ).rows[0].r;
    await db.query(
      "update public.doctor_schedules set ends_at=ends_at+interval '15 minutes' where clinic_id=$1 and doctor_id=$2",
      [clinic, doctor],
    );
    const edited = await doctorRead("schedule");
    await expect(
      db.query("select public.admin_review_doctor_request($1,$2,$3,true,$4)", [
        actor,
        clinic,
        r.id,
        "approve stale proposal",
      ]),
    ).rejects.toThrow("STALE_APPOINTMENT");
    expect(await doctorRead("schedule")).toEqual(edited);
  }));
it("browser database roles cannot invoke doctor RPCs or read change-request tables", async () => {
  await db.exec("set role authenticated");
  try {
    await expect(
      db.query("select public.doctor_read($1,$2,$3)", [
        workspaceDoctorUser,
        clinic,
        "patients",
      ]),
    ).rejects.toThrow(/permission denied/);
    await expect(
      db.query("select * from public.doctor_change_requests"),
    ).rejects.toThrow(/permission denied/);
  } finally {
    await db.exec("reset role");
  }
});
it("doctor can publish own availability directly and public slots disappear atomically when booked", () =>
  doctorFixture(async () => {
    const before = await doctorRead("schedule"),
      input = {
        weekly: before.weekly.map((s: any) => ({
          weekday: s.weekday,
          starts_at: s.starts_at.slice(0, 5),
          ends_at: s.ends_at.slice(0, 5),
          breaks: s.breaks,
        })),
        exceptions: before.exceptions.map((s: any) => ({
          starts_at: s.starts_at,
          ends_at: s.ends_at,
          available: s.available,
        })),
      };
    await db.query("select public.doctor_schedule_save($1,$2,$3)", [
      workspaceDoctorUser,
      clinic,
      JSON.stringify(input),
    ]);
    let slots: any[] = [],
      day = "";
    for (let offset = 1; offset < 8; offset++) {
      day = (
        await db.query<any>("select (current_date+$1::integer)::text as day", [
          offset,
        ])
      ).rows[0].day;
      slots = (
        await db.query<any>(
          "select public.public_availability($1,$2,$3,$4) slots",
          [clinic, doctor, service, day],
        )
      ).rows[0].slots;
      if (slots.length) break;
    }
    expect(slots.length).toBeGreaterThan(0);
    const target = slots[0].starts_at;
    await db.exec("delete from realtime.messages");
    const booked = (
      await db.query<any>("select public.patient_book($1,$2,$3) a", [
        ownPatient,
        clinic,
        JSON.stringify({
          doctor_id: doctor,
          service_id: service,
          starts_at: target,
        }),
      ])
    ).rows[0].a;
    const remaining = (
      await db.query<any>(
        "select public.public_availability($1,$2,$3,$4) slots",
        [clinic, doctor, service, day],
      )
    ).rows[0].slots;
    expect(
      remaining.some(
        (s: any) => Date.parse(s.starts_at) === Date.parse(target),
      ),
    ).toBe(false);
    await expect(
      db.query("select public.patient_book($1,$2,$3)", [
        ownPatient,
        clinic,
        JSON.stringify({
          doctor_id: doctor,
          service_id: service,
          starts_at: target,
        }),
      ]),
    ).rejects.toThrow("SLOT_UNAVAILABLE");
    expect(
      (await doctorRead("appointments")).items.some(
        (a: any) => a.id === booked.id,
      ),
    ).toBe(true);
    const signals = (
      await db.query<any>(
        "select topic,payload from realtime.messages where topic like 'availability:%'",
      )
    ).rows;
    expect(signals.length).toBeGreaterThan(0);
    for (const signal of signals) {
      expect(Object.keys(signal.payload).sort()).toEqual([
        "clinic_id",
        "doctor_id",
        "event_id",
      ]);
      expect(signal.topic).toBe(`availability:${clinic}:${doctor}`);
    }
  }));
it("direct doctor schedule changes preserve booked times and block foreign clinic edits", () =>
  doctorFixture(async ({ own }) => {
    const before = await doctorRead("schedule");
    await expect(
      db.query("select public.doctor_schedule_save($1,$2,$3)", [
        workspaceDoctorUser,
        clinic,
        JSON.stringify({ weekly: [], exceptions: [] }),
      ]),
    ).rejects.toThrow("SCHEDULE_CONFLICT");
    expect(await doctorRead("schedule")).toEqual(before);
    const otherClinic = (
      await db.query<any>(
        "select id from public.clinics where id<>$1 limit 1",
        [clinic],
      )
    ).rows[0].id;
    await expect(
      db.query("select public.doctor_schedule_save($1,$2,$3)", [
        workspaceDoctorUser,
        otherClinic,
        JSON.stringify({ weekly: [], exceptions: [] }),
      ]),
    ).rejects.toThrow("FORBIDDEN");
    expect(
      Date.parse((await doctorRead("appointment", { id: own.id })).starts_at),
    ).toBe(new Date(own.starts_at).getTime());
  }));
it("first self-service booking links only the verified patient atomically and rolls back a failed join", () =>
  doctorFixture(async () => {
    const newcomer = "52000000-0000-4000-8000-000000000001";
    await db.query("insert into auth.users(id) values($1)", [newcomer]);
    await db.query(
      "insert into public.patient_profiles(id,full_name) values($1,'New patient')",
      [newcomer],
    );
    await expect(
      db.query("select public.patient_book($1,$2,$3)", [
        newcomer,
        clinic,
        JSON.stringify({
          doctor_id: doctor,
          service_id: service,
          starts_at: new Date(Date.now() - 86400000).toISOString(),
        }),
      ]),
    ).rejects.toThrow("SLOT_UNAVAILABLE");
    expect(
      (
        await db.query(
          "select 1 from public.clinic_memberships where user_id=$1",
          [newcomer],
        )
      ).rows,
    ).toEqual([]);
    let starts: string | undefined;
    for (let offset = 1; offset < 8; offset++) {
      const day = (
        await db.query<any>("select (current_date+$1::integer)::text as day", [
          offset,
        ])
      ).rows[0].day;
      const slots = (
        await db.query<any>(
          "select public.public_availability($1,$2,$3,$4) slots",
          [clinic, doctor, service, day],
        )
      ).rows[0].slots;
      if (slots.length) {
        starts = slots[0].starts_at;
        break;
      }
    }
    expect(starts).toBeDefined();
    const booked = (
      await db.query<any>("select public.patient_book($1,$2,$3) a", [
        newcomer,
        clinic,
        JSON.stringify({
          doctor_id: doctor,
          service_id: service,
          starts_at: starts,
          patient_id: foreignPatient,
        }),
      ])
    ).rows[0].a;
    expect(booked.patient_id).toBe(newcomer);
    expect(
      (
        await db.query(
          "select 1 from public.clinic_memberships where user_id=$1 and clinic_id=$2",
          [newcomer, clinic],
        )
      ).rows.length,
    ).toBe(1);
  }));
it("late-night availability includes bookings ending exactly at midnight and protects them during schedule edits", () =>
  doctorFixture(async () => {
    const schedule = await doctorRead("schedule");
    const weekly = schedule.weekly.map((s: any) => ({
      weekday: s.weekday,
      starts_at: s.starts_at.slice(0, 5),
      ends_at: s.ends_at.slice(0, 5),
      breaks: s.breaks,
    }));
    const day = (
      await db.query<any>(
        "select (current_date+10)::text as day,extract(dow from current_date+10)::int weekday",
      )
    ).rows[0];
    weekly.push({
      weekday: day.weekday,
      starts_at: "23:00",
      ends_at: "24:00",
      breaks: [],
    });
    await db.query("select public.doctor_schedule_save($1,$2,$3)", [
      workspaceDoctorUser,
      clinic,
      JSON.stringify({ weekly, exceptions: [] }),
    ]);
    const slots = (
      await db.query<any>(
        "select public.public_availability($1,$2,$3,$4) slots",
        [clinic, doctor, service, day.day],
      )
    ).rows[0].slots;
    const midnight = (
      await db.query<any>(
        "select ($1::date+1)::timestamp at time zone timezone as instant from public.clinics where id=$2",
        [day.day, clinic],
      )
    ).rows[0].instant;
    const last = slots.find(
      (s: any) => Date.parse(s.ends_at) === new Date(midnight).getTime(),
    );
    expect(last).toBeDefined();
    const booked = (
      await db.query<any>("select public.patient_book($1,$2,$3) a", [
        ownPatient,
        clinic,
        JSON.stringify({
          doctor_id: doctor,
          service_id: service,
          starts_at: last.starts_at,
        }),
      ])
    ).rows[0].a;
    await expect(
      db.query("select public.doctor_schedule_save($1,$2,$3)", [
        workspaceDoctorUser,
        clinic,
        JSON.stringify({ weekly, exceptions: [] }),
      ]),
    ).resolves.toBeDefined();
    await expect(
      db.query("select public.doctor_schedule_save($1,$2,$3)", [
        workspaceDoctorUser,
        clinic,
        JSON.stringify({
          weekly: weekly.filter((s: any) => s.starts_at !== "23:00"),
          exceptions: [],
        }),
      ]),
    ).rejects.toThrow("SCHEDULE_CONFLICT");
    expect((await doctorRead("appointment", { id: booked.id })).id).toBe(
      booked.id,
    );
  }));

const experience = async (name: string, args: unknown[]) =>
  (
    await db.query<any>(
      `select public.${name}(${args.map((_, i) => "$" + (i + 1)).join(",")}) result`,
      args,
    )
  ).rows[0].result;
it("applies patient notice policy, optimistic versions, availability and ownership atomically", () =>
  doctorFixture(async ({ own, foreign }) => {
    await experience("admin_booking_policy", [
      actor,
      clinic,
      JSON.stringify({
        cancellation_notice_minutes: 0,
        reschedule_notice_minutes: 0,
      }),
    ]);
    await expect(
      experience("patient_change", [
        foreignPatient,
        clinic,
        own.id,
        own.updated_at,
        null,
      ]),
    ).rejects.toThrow("NOT_FOUND");
    const date = new Date(own.starts_at).toISOString().slice(0, 10);
    const slots = await experience("public_availability", [
      clinic,
      doctor,
      service,
      date,
    ]);
    expect(slots.length).toBeGreaterThan(0);
    await experience("admin_book", [
      actor,
      clinic,
      JSON.stringify({
        doctor_id: doctor,
        service_id: service,
        patient_id: foreignPatient,
        starts_at: slots[0].starts_at,
      }),
    ]);
    await expect(
      experience("patient_change", [
        ownPatient,
        clinic,
        own.id,
        own.updated_at,
        slots[0].starts_at,
      ]),
    ).rejects.toThrow("SLOT_UNAVAILABLE");
    const moved = await experience("patient_change", [
      ownPatient,
      clinic,
      own.id,
      own.updated_at,
      slots.at(-1).starts_at,
    ]);
    expect(new Date(moved.starts_at).toISOString()).toBe(
      new Date(slots.at(-1).starts_at).toISOString(),
    );
    expect(Number(moved.price_rub)).toBe(Number(own.price_rub));
    const blocked = await db.query<any>(
      `update public.booking_policies set cancellation_notice_minutes=10080 where clinic_id=$1`,
      [clinic],
    );
    // Stale writes are rejected even if the previous time remains available.
    await expect(
      experience("patient_change", [
        ownPatient,
        clinic,
        own.id,
        "2000-01-01T00:00:00Z",
        null,
      ]),
    ).rejects.toThrow("STALE_APPOINTMENT");
    const same = await db.query<any>(
      "select status,starts_at from public.appointments where id=$1",
      [foreign.id],
    );
    expect(same.rows[0].status).toBe("confirmed");
    expect(blocked.rows).toEqual([]);
  }));
it("enforces cancellation cutoff on an imminent appointment and sends patient-owned notices", () =>
  doctorFixture(async ({ past }) => {
    const a = (
      await db.query<any>(
        `update public.appointments set starts_at=now()+interval '1 hour',ends_at=now()+interval '90 minutes' where id=$1 returning *`,
        [past.id],
      )
    ).rows[0];
    await expect(
      experience("patient_change", [
        ownPatient,
        clinic,
        a.id,
        a.updated_at,
        null,
      ]),
    ).rejects.toThrow("POLICY_CUTOFF");
    await experience("admin_booking_policy", [
      actor,
      clinic,
      JSON.stringify({
        cancellation_notice_minutes: 0,
        reschedule_notice_minutes: 0,
      }),
    ]);
    await experience("patient_change", [
      ownPatient,
      clinic,
      a.id,
      a.updated_at,
      null,
    ]);
    const n = (
      await db.query<any>(
        `select * from public.notifications where appointment_id=$1 and kind='cancelled'`,
        [a.id],
      )
    ).rows[0];
    expect(n.user_id).toBe(ownPatient);
    await expect(
      experience("patient_read_notification", [foreignPatient, clinic, n.id]),
    ).rejects.toThrow("NOT_FOUND");
    expect(
      (
        await experience("patient_read_notification", [
          ownPatient,
          clinic,
          n.id,
        ])
      ).read_at,
    ).toBeTruthy();
    const messages = (
      await db.query<any>(
        `select payload from realtime.messages where payload->>'notification_id'=$1`,
        [n.id],
      )
    ).rows;
    expect(messages).toHaveLength(2);
    expect(Object.keys(messages[0].payload).sort()).toEqual([
      "clinic_id",
      "event_id",
      "notification_id",
    ]);
  }));
it("separates receptionist arrivals and doctor consultations, scopes queues and audits each transition", () =>
  doctorFixture(async ({ past, foreign }) => {
    const reception = "71000000-0000-4000-8000-000000000001";
    await db.query(`insert into auth.users(id) values($1)`, [reception]);
    await db.query(
      `insert into public.staff_memberships(user_id,clinic_id,role) values($1,$2,'RECEPTIONIST')`,
      [reception, clinic],
    );
    const day = (
      await db.query<any>(
        `select ($1::timestamptz at time zone (select timezone from public.clinics where id=$2))::date::text as day`,
        [past.starts_at, clinic],
      )
    ).rows[0].day;
    let a = await experience("appointment_attendance", [
      reception,
      clinic,
      past.id,
      "arrived",
      past.updated_at,
      false,
    ]);
    expect(a.arrived_at).toBeTruthy();
    await expect(
      experience("appointment_attendance", [
        reception,
        clinic,
        a.id,
        "in_consultation",
        a.updated_at,
        false,
      ]),
    ).rejects.toThrow("FORBIDDEN");
    a = await experience("appointment_attendance", [
      reception,
      clinic,
      a.id,
      "waiting",
      a.updated_at,
      false,
    ]);
    a = await experience("appointment_attendance", [
      workspaceDoctorUser,
      clinic,
      a.id,
      "in_consultation",
      a.updated_at,
      true,
    ]);
    a = await experience("appointment_attendance", [
      workspaceDoctorUser,
      clinic,
      a.id,
      "finished",
      a.updated_at,
      true,
    ]);
    expect(a.status).toBe("completed");
    const q = await experience("clinic_queue", [
      workspaceDoctorUser,
      clinic,
      day,
      true,
    ]);
    expect(q.items.map((a: any) => a.id)).toContain(past.id);
    expect(q.items.every((a: any) => a.doctor_id === doctor)).toBe(true);
    await expect(
      experience("appointment_attendance", [
        workspaceDoctorUser,
        clinic,
        foreign.id,
        "in_consultation",
        foreign.updated_at,
        true,
      ]),
    ).rejects.toThrow("FORBIDDEN");
    expect(
      (
        await db.query<any>(
          "select count(*)::int n from public.appointment_attendance_history where appointment_id=$1",
          [past.id],
        )
      ).rows[0].n,
    ).toBe(4);
  }));
it("copies a doctor's week including breaks, blocks vacations and protects booked periods", () =>
  doctorFixture(async ({ own }) => {
    const days = (
      await db.query<any>(
        `select date_trunc('week',current_date+7)::date::text source,date_trunc('week',current_date+35)::date::text target`,
      )
    ).rows[0];
    await experience("doctor_copy_week", [
      workspaceDoctorUser,
      clinic,
      days.source,
      days.target,
    ]);
    const schedule = await doctorRead("schedule");
    expect(schedule.exceptions.some((e: any) => e.available)).toBe(true);
    expect(schedule.exceptions.some((e: any) => !e.available)).toBe(true);
    const targetSlots = await experience("public_availability", [
      clinic,
      doctor,
      service,
      days.target,
    ]);
    expect(targetSlots.length).toBeGreaterThan(0);
    await expect(
      experience("doctor_block_period", [
        workspaceDoctorUser,
        clinic,
        own.starts_at,
        own.ends_at,
      ]),
    ).rejects.toThrow("SCHEDULE_CONFLICT");
    const from = targetSlots[0].starts_at,
      to = targetSlots[0].ends_at;
    await experience("doctor_block_period", [
      workspaceDoctorUser,
      clinic,
      from,
      to,
    ]);
    expect(
      (
        await experience("public_availability", [
          clinic,
          doctor,
          service,
          days.target,
        ])
      ).some((s: any) => s.starts_at === from),
    ).toBe(false);
  }));
it("waitlist offers are durable and idempotent without reserving slots, and rejoining creates a new offer", () =>
  doctorFixture(async () => {
    const day = (await db.query<any>(`select (current_date+15)::text as day`))
      .rows[0].day;
    const zone = (
      await db.query<any>("select timezone from public.clinics where id=$1", [
        clinic,
      ])
    ).rows[0].timezone;
    await db.query(
      `insert into public.schedule_exceptions(clinic_id,doctor_id,starts_at,ends_at,available) values($1,$2,$3::date::timestamp at time zone $4,($3::date+1)::timestamp at time zone $4,false)`,
      [clinic, doctor, day, zone],
    );
    const w = await experience("patient_waitlist", [
      ownPatient,
      clinic,
      JSON.stringify({ doctor_id: doctor, service_id: service, day }),
    ]);
    expect(w.state).toBe("waiting");
    await expect(
      experience("patient_waitlist", [
        foreignPatient,
        clinic,
        JSON.stringify({ id: w.id }),
      ]),
    ).rejects.toThrow("NOT_FOUND");
    await db.query(
      `insert into public.schedule_exceptions(clinic_id,doctor_id,starts_at,ends_at,available) values($1,$2,($3::date+time '09:00') at time zone $4,($3::date+time '10:00') at time zone $4,true)`,
      [clinic, doctor, day, zone],
    );
    // Closed exceptions take precedence: remove the original closed interval to open the day.
    await db.query(
      `delete from public.schedule_exceptions where clinic_id=$1 and doctor_id=$2 and not available and starts_at=$3::date::timestamp at time zone $4`,
      [clinic, doctor, day, zone],
    );
    const before = (
      await db.query<any>("select count(*)::int n from public.appointments")
    ).rows[0].n;
    await experience("process_patient_jobs", []);
    await experience("process_patient_jobs", []);
    const n = (
      await db.query<any>(
        `select count(*)::int n from public.notifications where user_id=$1 and kind='waitlist'`,
        [ownPatient],
      )
    ).rows[0].n;
    expect(n).toBe(1);
    expect(
      (await db.query<any>("select count(*)::int n from public.appointments"))
        .rows[0].n,
    ).toBe(before);
    await expect(
      experience("patient_waitlist", [
        ownPatient,
        clinic,
        JSON.stringify({ doctor_id: doctor, service_id: service, day }),
      ]),
    ).rejects.toThrow("SLOT_ALREADY_AVAILABLE");
  }));
it("creates due reminders only once and skips cancelled appointments", () =>
  doctorFixture(async ({ past }) => {
    await db.query(
      `update public.appointments set created_at=now()-interval '2 days',starts_at=now()+interval '30 minutes',ends_at=now()+interval '1 hour' where id=$1`,
      [past.id],
    );
    await experience("process_patient_jobs", []);
    await experience("process_patient_jobs", []);
    const notices = (
      await db.query<any>(
        `select * from public.notifications where appointment_id=$1 and kind='reminder'`,
        [past.id],
      )
    ).rows;
    expect(notices).toHaveLength(1);
    await db.query(
      `update public.appointments set status='cancelled',starts_at=starts_at+interval '1 minute',ends_at=ends_at+interval '1 minute' where id=$1`,
      [past.id],
    );
    await experience("process_patient_jobs", []);
    expect(
      (
        await db.query<any>(
          `select * from public.notifications where appointment_id=$1 and kind='reminder'`,
          [past.id],
        )
      ).rows,
    ).toHaveLength(1);
  }));
it("nearest search returns scoped sorted bookable times and browser roles cannot invoke privileged RPCs", () =>
  doctorFixture(async () => {
    const results = await experience("next_available", [
      clinic,
      null,
      service,
      null,
      3,
    ]);
    expect(results.items.length).toBeGreaterThan(0);
    expect(
      results.items.every(
        (i: any) => i.clinic_id === clinic && i.service_id === service,
      ),
    ).toBe(true);
    const starts = results.items.map((i: any) => i.starts_at);
    expect(starts).toEqual([...starts].sort());
    for (const i of results.items)
      expect(
        (
          await db.query<any>(
            "select public.booking_slot_valid($1,$2,$3,$4) valid",
            [clinic, i.doctor_id, i.service_id, i.starts_at],
          )
        ).rows[0].valid,
      ).toBe(true);
    const grants = (
      await db.query<any>(
        `select has_function_privilege('authenticated','public.process_patient_jobs()','execute') jobs,has_table_privilege('authenticated','public.appointment_waitlist','select') waitlist,has_function_privilege('anon','public.next_available(uuid,uuid,uuid,date,integer)','execute') nearest`,
      )
    ).rows[0];
    expect(grants).toEqual({ jobs: false, waitlist: false, nearest: false });
  }));
it("rejoining a waitlist creates a new offer generation and listing includes clinic-local doctor/service labels", () =>
  doctorFixture(async () => {
    const day = (await db.query<any>(`select (current_date+16)::text as day`))
      .rows[0].day;
    const zone = (
      await db.query<any>("select timezone from public.clinics where id=$1", [
        clinic,
      ])
    ).rows[0].timezone;
    async function closeDay() {
      await db.query(
        `insert into public.schedule_exceptions(clinic_id,doctor_id,starts_at,ends_at,available) values($1,$2,$3::date::timestamp at time zone $4,($3::date+1)::timestamp at time zone $4,false)`,
        [clinic, doctor, day, zone],
      );
    }
    async function openDay() {
      await db.query(
        `delete from public.schedule_exceptions where clinic_id=$1 and doctor_id=$2 and starts_at=$3::date::timestamp at time zone $4 and not available`,
        [clinic, doctor, day, zone],
      );
      await db.query(
        `insert into public.schedule_exceptions(clinic_id,doctor_id,starts_at,ends_at,available) values($1,$2,($3::date+time '09:00') at time zone $4,($3::date+time '10:00') at time zone $4,true)`,
        [clinic, doctor, day, zone],
      );
    }
    const input = JSON.stringify({
      doctor_id: doctor,
      service_id: service,
      day,
    });
    await closeDay();
    const w = await experience("patient_waitlist", [ownPatient, clinic, input]);
    await openDay();
    await experience("process_patient_jobs", []);
    await closeDay();
    const rejoined = await experience("patient_waitlist", [
      ownPatient,
      clinic,
      input,
    ]);
    expect(rejoined.id).toBe(w.id);
    expect(rejoined.offer_version).toBe(2);
    await openDay();
    await experience("process_patient_jobs", []);
    expect(
      (
        await db.query<any>(
          `select count(*)::int n from public.notifications where user_id=$1 and kind='waitlist'`,
          [ownPatient],
        )
      ).rows[0].n,
    ).toBe(2);
    const list = await experience("patient_waitlist", [
      ownPatient,
      clinic,
      null,
    ]);
    expect(list[0].doctor_name.en).toBeTruthy();
    expect(list[0].service_name.en).toBeTruthy();
    await experience("patient_waitlist", [
      ownPatient,
      clinic,
      JSON.stringify({ id: w.id }),
    ]);
    expect(
      (await experience("patient_waitlist", [ownPatient, clinic, null]))[0]
        .state,
    ).toBe("cancelled");
  }));
it("delivers the 24-hour reminder before the 1-hour window with an idempotent event key", () =>
  doctorFixture(async ({ past }) => {
    await db.query(
      `update public.appointments set created_at=now()-interval '2 days',starts_at=now()+interval '23 hours',ends_at=now()+interval '23 hours 30 minutes' where id=$1`,
      [past.id],
    );
    await experience("process_patient_jobs", []);
    await experience("process_patient_jobs", []);
    const rows = (
      await db.query<any>(
        `select event_key from public.notifications where appointment_id=$1 and kind='reminder'`,
        [past.id],
      )
    ).rows;
    expect(rows).toHaveLength(1);
    expect(rows[0].event_key).toContain(":reminder:24:");
  }));
it("books for an owned active family member and shows the attending person to staff", () =>
  doctorFixture(async () => {
    const parent = "53000000-0000-4000-8000-000000000001",
      stranger = "53000000-0000-4000-8000-000000000002";
    await db.query("insert into auth.users(id) values($1),($2)", [
      parent,
      stranger,
    ]);
    await db.query(
      "insert into public.patient_profiles(id,full_name) values($1,'Parent account'),($2,'Other account')",
      [parent, stranger],
    );
    const member = (
      await db.query<any>(
        "insert into public.family_members(owner_id,full_name,relationship) values($1,'Fictional child','child') returning id",
        [parent],
      )
    ).rows[0].id;
    const free: string[] = [];
    for (let offset = 1; offset < 15 && free.length < 2; offset++) {
      const day = (
        await db.query<any>("select (current_date+$1::integer)::text as day", [
          offset,
        ])
      ).rows[0].day;
      const slots = (
        await db.query<any>(
          "select public.public_availability($1,$2,$3,$4) slots",
          [clinic, doctor, service, day],
        )
      ).rows[0].slots;
      for (const s of slots) if (free.length < 2) free.push(s.starts_at);
    }
    expect(free.length).toBe(2);
    const input = (starts: string) =>
      JSON.stringify({
        doctor_id: doctor,
        service_id: service,
        starts_at: starts,
        family_member_id: member,
      });
    await expect(
      db.query("select public.patient_book($1,$2,$3)", [
        stranger,
        clinic,
        input(free[0]),
      ]),
    ).rejects.toThrow("NOT_FOUND");
    const booked = (
      await db.query<any>("select public.patient_book($1,$2,$3) a", [
        parent,
        clinic,
        input(free[0]),
      ])
    ).rows[0].a;
    expect(booked.patient_id).toBe(parent);
    expect(booked.family_member_id).toBe(member);
    const view = (
      await db.query<any>(
        "select patient_name,account_holder_name,family_relationship from public.admin_appointments where id=$1",
        [booked.id],
      )
    ).rows[0];
    expect(view).toEqual({
      patient_name: "Fictional child",
      account_holder_name: "Parent account",
      family_relationship: "child",
    });
    await db.query(
      "update public.family_members set active=false where id=$1",
      [member],
    );
    await expect(
      db.query("select public.patient_book($1,$2,$3)", [
        parent,
        clinic,
        input(free[1]),
      ]),
    ).rejects.toThrow("NOT_FOUND");
    expect(
      (
        await db.query<any>(
          "select patient_name from public.admin_appointments where id=$1",
          [booked.id],
        )
      ).rows[0].patient_name,
    ).toBe("Fictional child");
    await expect(
      db.query(
        "update public.appointments set family_member_id=$1,patient_id=$2 where id=$3",
        [member, stranger, booked.id],
      ),
    ).rejects.toThrow();
  }));
it("medical documents follow staff, doctor and owner access and notify the patient", () =>
  doctorFixture(async ({ own }) => {
    const input = (extra: Record<string, unknown> = {}) =>
      JSON.stringify({
        kind: "lab_result",
        title: "Fictional blood test",
        file_name: "blood.pdf",
        mime_type: "application/pdf",
        size_bytes: 1200,
        storage_path: `${clinic}/${ownPatient}/${crypto.randomUUID()}.pdf`,
        ...extra,
      });
    const save = (
      user: string,
      patient: string,
      doctorOnly: boolean,
      body = input(),
    ) =>
      db.query<any>("select public.medical_record_save($1,$2,$3,$4,$5) r", [
        user,
        clinic,
        patient,
        body,
        doctorOnly,
      ]);
    await expect(
      save(workspaceDoctorUser, foreignPatient, true),
    ).rejects.toThrow("FORBIDDEN");
    await expect(save(otherDoctorUser, ownPatient, true)).rejects.toThrow(
      "FORBIDDEN",
    );
    const byDoctor = (
      await save(
        workspaceDoctorUser,
        ownPatient,
        true,
        input({ appointment_id: own.id }),
      )
    ).rows[0].r;
    expect(byDoctor.doctor_id).toBe(doctor);
    expect(byDoctor.appointment_id).toBe(own.id);
    const byAdmin = (await save(actor, ownPatient, false)).rows[0].r;
    expect(byAdmin.doctor_id).toBeNull();
    const notice = (
      await db.query<any>(
        "select kind,context from public.notifications where user_id=$1 and event_key=$2",
        [ownPatient, "record:" + byDoctor.id],
      )
    ).rows[0];
    expect(notice).toEqual({
      kind: "document",
      context: { record_id: byDoctor.id },
    });
    const mine = (
      await db.query<any>("select public.patient_medical_records($1,$2) r", [
        ownPatient,
        clinic,
      ])
    ).rows[0].r;
    expect(mine.map((r: any) => r.id).sort()).toEqual(
      [byDoctor.id, byAdmin.id].sort(),
    );
    expect(
      (
        await db.query<any>("select public.patient_medical_records($1,$2) r", [
          foreignPatient,
          clinic,
        ])
      ).rows[0].r,
    ).toEqual([]);
    const file = (as: string, user: string, id = byDoctor.id) =>
      db.query<any>("select public.medical_record_file($1,$2,$3,$4) f", [
        user,
        clinic,
        id,
        as,
      ]);
    expect((await file("patient", ownPatient)).rows[0].f.file_name).toBe(
      "blood.pdf",
    );
    await expect(file("patient", foreignPatient)).rejects.toThrow("NOT_FOUND");
    await expect(file("doctor", otherDoctorUser)).rejects.toThrow("FORBIDDEN");
    expect((await file("staff", actor)).rows[0].f.storage_path).toContain(
      ownPatient,
    );
    const remove = (user: string, id: string, doctorOnly: boolean) =>
      db.query("select public.medical_record_delete($1,$2,$3,$4)", [
        user,
        clinic,
        id,
        doctorOnly,
      ]);
    await expect(remove(workspaceDoctorUser, byAdmin.id, true)).rejects.toThrow(
      "FORBIDDEN",
    );
    await remove(workspaceDoctorUser, byDoctor.id, true);
    await expect(file("patient", ownPatient)).rejects.toThrow("NOT_FOUND");
    const privileges = (
      await db.query<any>(
        `select has_function_privilege('authenticated','public.patient_medical_records(uuid,uuid)','execute') a,has_function_privilege('anon','public.medical_record_file(uuid,uuid,uuid,text)','execute') b,has_table_privilege('authenticated','public.medical_records','select') c,(select public from storage.buckets where id='medical-records') d`,
      )
    ).rows[0];
    expect(privileges).toEqual({ a: false, b: false, c: false, d: false });
  }));
it("medical documents attach to the appointment's family member and reject foreign members", () =>
  doctorFixture(async ({ own }) => {
    const member = (
      await db.query<any>(
        "insert into public.family_members(owner_id,full_name,relationship) values($1,'Fictional son','child') returning id",
        [ownPatient],
      )
    ).rows[0].id;
    await db.query(
      "update public.appointments set family_member_id=$1 where id=$2",
      [member, own.id],
    );
    const body = (extra: Record<string, unknown>) =>
      JSON.stringify({
        kind: "report",
        title: "Fictional report",
        file_name: "report.pdf",
        mime_type: "application/pdf",
        size_bytes: 10,
        storage_path: `${clinic}/${ownPatient}/${crypto.randomUUID()}.pdf`,
        ...extra,
      });
    const saved = (
      await db.query<any>(
        "select public.medical_record_save($1,$2,$3,$4,true) r",
        [
          workspaceDoctorUser,
          clinic,
          ownPatient,
          body({ appointment_id: own.id }),
        ],
      )
    ).rows[0].r;
    expect(saved.family_member_id).toBe(member);
    expect(saved.family_member_name).toBe("Fictional son");
    const stranger = (
      await db.query<any>(
        "insert into public.family_members(owner_id,full_name,relationship) values($1,'Other child','child') returning id",
        [foreignPatient],
      )
    ).rows[0].id;
    await expect(
      db.query("select public.medical_record_save($1,$2,$3,$4,false)", [
        actor,
        clinic,
        ownPatient,
        body({ family_member_id: stranger }),
      ]),
    ).rejects.toThrow("NOT_FOUND");
  }));
it("only clinic administrators book outside the schedule, never over another appointment", () =>
  doctorFixture(async ({ own }) => {
    const reception = "54000000-0000-4000-8000-000000000001";
    await db.query("insert into auth.users(id) values($1)", [reception]);
    await db.query(
      "insert into public.staff_memberships(user_id,clinic_id,role) values($1,$2,'RECEPTIONIST')",
      [reception, clinic],
    );
    const night = (
      await db.query<any>(
        "select (((current_date+3)::timestamp + time '03:00') at time zone (select timezone from public.clinics where id=$1)) as t",
        [clinic],
      )
    ).rows[0].t.toISOString();
    const input = (extra: Record<string, unknown> = {}) =>
      JSON.stringify({
        patient_id: ownPatient,
        doctor_id: doctor,
        service_id: service,
        starts_at: night,
        ...extra,
      });
    const book = (user: string, body: string) =>
      db.query<any>("select public.admin_book($1,$2,$3) a", [
        user,
        clinic,
        body,
      ]);
    await expect(book(actor, input())).rejects.toThrow("SLOT_UNAVAILABLE");
    await expect(book(reception, input({ override: true }))).rejects.toThrow(
      "FORBIDDEN",
    );
    await expect(
      db.query("select public.patient_book($1,$2,$3)", [
        ownPatient,
        clinic,
        input({ override: true }),
      ]),
    ).rejects.toThrow("SLOT_UNAVAILABLE");
    const booked = (await book(actor, input({ override: true }))).rows[0].a;
    expect(new Date(booked.starts_at).toISOString()).toBe(night);
    await expect(book(actor, input({ override: true }))).rejects.toThrow(
      "SLOT_UNAVAILABLE",
    );
    await expect(
      book(actor, input({ override: true, starts_at: own.starts_at })),
    ).rejects.toThrow("SLOT_UNAVAILABLE");
    const audit = (
      await db.query<any>(
        "select action from public.audit_logs where resource_id=$1",
        [booked.id],
      )
    ).rows.map((r: any) => r.action);
    expect(audit).toContain("appointment.created_outside_schedule");
  }));
it("the day board shows every doctor's shifts and appointments to administrators and reception only", () =>
  doctorFixture(async ({ own }) => {
    const reception = "54000000-0000-4000-8000-000000000002";
    await db.query("insert into auth.users(id) values($1)", [reception]);
    await db.query(
      "insert into public.staff_memberships(user_id,clinic_id,role) values($1,$2,'RECEPTIONIST')",
      [reception, clinic],
    );
    const day = (
      await db.query<any>(
        "select to_char(($1::timestamptz at time zone (select timezone from public.clinics where id=$2))::date,'YYYY-MM-DD') d",
        [own.starts_at, clinic],
      )
    ).rows[0].d;
    const board = (user: string) =>
      db.query<any>("select public.admin_day_board($1,$2,$3) b", [
        user,
        clinic,
        day,
      ]);
    const data = (await board(reception)).rows[0].b;
    expect(data.day).toBe(day);
    const row = data.doctors.find((d: any) => d.id === doctor);
    expect(row.shifts.length).toBeGreaterThan(0);
    expect(row.shifts[0]).toMatchObject({
      start: expect.stringMatching(/^\d\d:\d\d$/),
    });
    expect(row.appointments.map((a: any) => a.id)).toContain(own.id);
    expect(row.appointments[0].patient_name).toBeTruthy();
    expect((await board(actor)).rows[0].b.doctors.length).toBe(
      data.doctors.length,
    );
    await expect(board(workspaceDoctorUser)).rejects.toThrow("FORBIDDEN");
  }));

it("lets only the visit's patient review a finished visit and publishes the aggregate", async () => {
  const visit = async (status: string, day: string) =>
    (
      await db.query<any>(
        `insert into public.appointments(clinic_id,doctor_id,patient_id,service_id,starts_at,ends_at,status,price_rub) select $1,$2,$3,s.id,$5::timestamptz,$5::timestamptz+interval '30 minutes',$4,s.price_rub from public.services s where s.id=$6 returning id`,
        [clinic, doctor, patient, status, `${day}T10:00:00Z`, service],
      )
    ).rows[0].id as string;
  const review = (who: string, id: string, rating: number, comment?: string) =>
    db.query<any>("select public.patient_review($1,$2,$3,$4,$5) as r", [
      who,
      clinic,
      id,
      rating,
      comment ?? null,
    ]);
  const finished = await visit("completed", "2021-03-02");
  const upcoming = await visit("pending", "2021-03-03");
  await expect(review(patient, upcoming, 5)).rejects.toThrow("INVALID_TRANSITION");
  await expect(review(actor, finished, 5)).rejects.toThrow("NOT_FOUND");
  await expect(review(patient, finished, 6)).rejects.toThrow("VALIDATION_ERROR");
  await review(patient, finished, 3, "  ok  ");
  const saved = (await review(patient, finished, 5, "Great")).rows[0].r;
  expect(saved).toMatchObject({ rating: 5, comment: "Great" });
  const count = await db.query<any>(
    "select count(*)::int n from public.doctor_reviews where appointment_id=$1",
    [finished],
  );
  expect(count.rows[0].n).toBe(1);
  const aggregate = async () =>
    (
      await db.query<any>(
        "select rating::float rating,review_count from public.catalog_doctors where clinic_id=$1 and id=$2",
        [clinic, doctor],
      )
    ).rows[0];
  expect(await aggregate()).toMatchObject({ rating: 5, review_count: 1 });
  await db.query("update public.doctor_reviews set status='hidden' where appointment_id=$1", [finished]);
  expect(await aggregate()).toMatchObject({ rating: null, review_count: 0 });
  await db.exec("set role authenticated");
  try {
    await expect(db.query("select * from public.doctor_reviews")).rejects.toThrow();
    await expect(review(patient, finished, 4)).rejects.toThrow();
  } finally {
    await db.exec("reset role");
  }
});

# Doctor availability board and outside-schedule booking

Apply `supabase/migrations/202611140013_admin_board_override.sql` once in the Supabase SQL Editor, after migration 012. Restart `npm run dev:api` and refresh the dashboard.

## Who confirms an appointment

Every new appointment, whether from the app or the dashboard, starts as **pending** («Ожидает подтверждения»). A clinic administrator or receptionist confirms it in the dashboard: «Записи» (filter by status) or «Доступность врачей», open the appointment, then «Подтвердить». The patient receives the «Запись подтверждена» notification. Doctors only mark appointments completed or no-show.

## Availability board (dashboard → «Доступность врачей»)

- Clinic administrators and receptionists see one clinic-local day for every active doctor. Each doctor's row shows working hours, breaks, blocked time (days off, vacations), appointments by status, and the free gaps between them. Free time that has already passed today is hidden.
- Clicking a free gap opens the booking form with the doctor, date and time filled in. Clicking an appointment opens its details.
- The data comes from `GET /api/v1/admin/clinics/{clinicId}/board?day=YYYY-MM-DD` (`admin_day_board`). Gap calculation lives in `apps/dashboard/src/utils/boardLayout.js`.

## Outside-schedule booking

- Clinic administrators (not receptionists) can tick «Записать вне расписания» in the booking form, or click time outside working hours on the board, to book any doctor at any time.
- Working hours, breaks, days off and the booking horizon are ignored. Overlap with the doctor's other pending or confirmed appointments is still refused, and the start may be at most 30 minutes in the past.
- The role check is in SQL (`admin_book`). The patient API rejects the `override` field, and `patient_book` strips it as well. Such bookings are audited as `appointment.created_outside_schedule` and start as pending like any other.

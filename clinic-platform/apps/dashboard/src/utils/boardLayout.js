import { DateTime } from "luxon";

// Minutes since the clinic-local midnight of `day` (0..1440), clamped to the day.
export function minutesOf(iso, day, zone) {
  const start = DateTime.fromISO(day, { zone }).startOf("day");
  const value = DateTime.fromISO(iso)
    .setZone(zone)
    .diff(start, "minutes").minutes;
  return Math.max(0, Math.min(1440, Math.round(value)));
}
export const clock = (hhmm) => {
  const [h, m] = hhmm.split(":").map(Number);
  return h * 60 + m;
};
export const label = (minutes) =>
  `${String(Math.floor(minutes / 60)).padStart(2, "0")}:${String(minutes % 60).padStart(2, "0")}`;

// Removes every `cut` interval from `ranges`; all values are [start, end) minutes.
export function subtract(ranges, cuts) {
  let out = ranges.map((r) => ({ ...r }));
  for (const c of cuts) {
    out = out.flatMap((r) => {
      if (c.end <= r.start || c.start >= r.end) return [r];
      return [
        ...(c.start > r.start ? [{ ...r, end: c.start }] : []),
        ...(c.end < r.end ? [{ ...r, start: c.end }] : []),
      ];
    });
  }
  return out;
}

// One doctor's day: working time, breaks, blocks, appointments and the free gaps between them.
// `notBefore` (minutes) hides free time that has already passed today.
export function buildRow(doctor, day, zone, minFree = 15, notBefore = 0) {
  const shifts = doctor.shifts.map((s) => ({
    start: clock(s.start),
    end: clock(s.end),
  }));
  const breaks = doctor.shifts.flatMap((s) =>
    (s.breaks || []).map((b) => ({ start: clock(b.start), end: clock(b.end) })),
  );
  const span = (e) => ({
    start: minutesOf(e.starts_at, day, zone),
    end: minutesOf(e.ends_at, day, zone),
  });
  const extra = doctor.exceptions.filter((e) => e.available).map(span);
  const blocks = doctor.exceptions.filter((e) => !e.available).map(span);
  const appointments = doctor.appointments.map((a) => ({ ...a, ...span(a) }));
  const work = subtract([...shifts, ...extra], [...breaks, ...blocks]);
  // Every listed appointment occupies time (cancelled ones are not sent).
  const free = subtract(work, [
    ...appointments,
    ...(notBefore > 0 ? [{ start: 0, end: notBefore }] : []),
  ]).filter((f) => f.end - f.start >= minFree);
  return { work, breaks, blocks, appointments, free };
}

// Visible hour range for the board: every shift and appointment, at least 08:00–20:00.
export function hourRange(rows) {
  const starts = rows.flatMap((r) =>
    [...r.work, ...r.appointments].map((x) => x.start),
  );
  const ends = rows.flatMap((r) =>
    [...r.work, ...r.appointments].map((x) => x.end),
  );
  const from = Math.min(8 * 60, ...starts);
  const to = Math.max(20 * 60, ...ends);
  return [Math.floor(from / 60) * 60, Math.min(1440, Math.ceil(to / 60) * 60)];
}

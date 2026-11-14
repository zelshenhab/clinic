import { useMemo, useState } from "react";
import { DateTime } from "luxon";
import { ChevronLeft, ChevronRight, Plus } from "lucide-react";
import { useAdminQuery } from "../../hooks/useAdmin";
import { useClinic } from "../../contexts/ClinicContext";
import { useLocale } from "../../contexts/LocaleContext";
import { PageHeader, QueryState, Dialog, Empty } from "../../components/Shared";
import { clinicNow } from "../../utils/time";
import { buildRow, hourRange, label } from "../../utils/boardLayout";
import BookingForm from "./BookingForm";
import AppointmentDetail from "./AppointmentDetail";

// One clinic-local day for every doctor: free time, appointments, breaks and blocks side by side.
export default function AvailabilityPage() {
  const { clinic, access } = useClinic(),
    { t, locale } = useLocale(),
    today = clinicNow(clinic.timezone).toISODate();
  const [day, setDay] = useState(today),
    [booking, setBooking] = useState(null),
    [detail, setDetail] = useState(null);
  const query = useAdminQuery("board", { day });
  const canOverride = ["CLINIC_ADMIN", "SUPER_ADMIN"].includes(access?.role);
  const shift = (n) =>
    setDay(DateTime.fromISO(day).plus({ days: n }).toISODate());
  return (
    <>
      <PageHeader
        title={t("availability")}
        subtitle={t("availabilityHelp")}
        actions={
          <button className="button" onClick={() => setBooking({ date: day })}>
            <Plus size={17} />
            {t("book")}
          </button>
        }
      />
      <div className="calendar-toolbar">
        <div className="inline-fields">
          <button
            className="icon-button"
            aria-label={t("previous")}
            onClick={() => shift(-1)}
          >
            <ChevronLeft size={18} />
          </button>
          <button className="button secondary" onClick={() => setDay(today)}>
            {t("today")}
          </button>
          <button
            className="icon-button"
            aria-label={t("next")}
            onClick={() => shift(1)}
          >
            <ChevronRight size={18} />
          </button>
          <input
            type="date"
            aria-label={t("date")}
            value={day}
            onChange={(e) => e.target.value && setDay(e.target.value)}
          />
          <strong className="board-day">
            {capitalize(
              DateTime.fromISO(day).setLocale(locale).toFormat("cccc, d MMMM"),
            )}
          </strong>
        </div>
        <div className="board-legend">
          <span className="free">{t("freeTime")}</span>
          <span className="confirmed">{t("confirmed")}</span>
          <span className="pending">{t("pending")}</span>
          <span className="pause">{t("breakOrOff")}</span>
          <span className="blocked">{t("blockedTime")}</span>
        </div>
      </div>
      <QueryState query={query}>
        {(data) => (
          <Board
            data={data}
            today={today}
            canOverride={canOverride}
            onBook={setBooking}
            onOpen={setDetail}
          />
        )}
      </QueryState>
      {booking && (
        <Dialog title={t("book")} onClose={() => setBooking(null)}>
          <BookingForm prefill={booking} onDone={() => setBooking(null)} />
        </Dialog>
      )}
      {detail && (
        <AppointmentDetail id={detail} onClose={() => setDetail(null)} />
      )}
    </>
  );
}

function Board({ data, today, canOverride, onBook, onOpen }) {
  const { t, text } = useLocale(),
    { clinic } = useClinic();
  const now =
    data.day === today
      ? Math.floor(
          clinicNow(clinic.timezone).diff(
            clinicNow(clinic.timezone).startOf("day"),
            "minutes",
          ).minutes,
        )
      : null;
  const rows = useMemo(
    () =>
      data.doctors.map((d) => ({
        doctor: d,
        ...buildRow(d, data.day, data.timezone, data.step, now ?? 0),
      })),
    [data, now],
  );
  if (!rows.length) return <Empty label={t("noDoctors")} />;
  const [from, to] = hourRange(rows),
    width = to - from,
    pct = (m) => ((m - from) / width) * 100,
    hours = Array.from({ length: width / 60 + 1 }, (_, i) => from + i * 60);
  const place = (x) => ({
    left: `${pct(Math.max(x.start, from))}%`,
    width: `${pct(Math.min(x.end, to)) - pct(Math.max(x.start, from))}%`,
  });
  // A click on time outside working hours books there (administrators only).
  const offHours = (e, doctor) => {
    if (!canOverride || e.target !== e.currentTarget) return;
    const box = e.currentTarget.getBoundingClientRect();
    const minute =
      from +
      Math.floor((((e.clientX - box.left) / box.width) * width) / 15) * 15;
    onBook({
      doctor_id: doctor.id,
      date: data.day,
      time: label(minute),
      override: true,
    });
  };
  return (
    <section className="panel board">
      <div className="board-row board-head">
        <div />
        <div className="board-hours">
          {hours.map((h) => (
            <span key={h} style={{ left: `${pct(h)}%` }}>
              {label(h)}
            </span>
          ))}
        </div>
      </div>
      {rows.map((row) => {
        const booked = row.appointments.filter((a) =>
            ["pending", "confirmed"].includes(a.status),
          ).length,
          freeMinutes = row.free.reduce((s, f) => s + f.end - f.start, 0);
        return (
          <div className="board-row" key={row.doctor.id}>
            <div className="board-doctor">
              <strong>{text(row.doctor.name)}</strong>
              <small>
                {row.work.length
                  ? `${t("booked")}: ${booked} · ${t("freeTime")}: ${Math.floor(freeMinutes / 60)} ${t("hoursShort")} ${freeMinutes % 60} ${t("minutesShort")}`
                  : t("dayOff")}
              </small>
            </div>
            <div
              className={`board-track ${canOverride ? "overridable" : ""}`}
              title={canOverride ? t("overrideClick") : undefined}
              onClick={(e) => offHours(e, row.doctor)}
            >
              {hours.map((h) => (
                <i
                  key={h}
                  className="board-grid"
                  style={{ left: `${pct(h)}%` }}
                />
              ))}
              {row.work.map((w, i) => (
                <span key={"w" + i} className="board-work" style={place(w)} />
              ))}
              {row.breaks.map((b, i) => (
                <span key={"b" + i} className="board-pause" style={place(b)} />
              ))}
              {row.blocks.map((b, i) => (
                <span
                  key={"x" + i}
                  className="board-blocked"
                  style={place(b)}
                  title={`${t("blockedTime")} ${label(b.start)}–${label(b.end)}`}
                />
              ))}
              {row.free.map((f, i) => (
                <button
                  key={"f" + i}
                  className="board-free"
                  style={place(f)}
                  title={`${t("freeTime")} ${label(f.start)}–${label(f.end)}`}
                  onClick={() =>
                    onBook({
                      doctor_id: row.doctor.id,
                      date: data.day,
                      time: label(f.start),
                    })
                  }
                >
                  <span>
                    {label(f.start)}–{label(f.end)}
                  </span>
                </button>
              ))}
              {row.appointments.map((a) => (
                <button
                  key={a.id}
                  className={`board-appointment ${a.status}`}
                  style={place(a)}
                  title={`${label(a.start)}–${label(a.end)} · ${a.patient_name} · ${text(a.service_name)}`}
                  onClick={() => onOpen(a.id)}
                >
                  <strong>{label(a.start)}</strong>
                  <span>{a.patient_name}</span>
                </button>
              ))}
              {now !== null && now >= from && now <= to && (
                <i className="board-now" style={{ left: `${pct(now)}%` }} />
              )}
            </div>
          </div>
        );
      })}
    </section>
  );
}

const capitalize = (s) => s.charAt(0).toUpperCase() + s.slice(1);

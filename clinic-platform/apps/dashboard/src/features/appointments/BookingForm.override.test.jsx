// @vitest-environment jsdom
import { it, expect, vi, afterEach } from "vitest";
import {
  render,
  screen,
  fireEvent,
  waitFor,
  cleanup,
} from "@testing-library/react";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { LocaleProvider } from "../../contexts/LocaleContext";
import { ToastProvider } from "../../contexts/ToastContext";
import { api } from "../../services/api";
import BookingForm from "./BookingForm";
import { DateTime } from "luxon";
// Always a future clinic-local day, so the date field's minimum never rejects it.
const day = DateTime.now()
  .setZone("Europe/Moscow")
  .plus({ days: 7 })
  .toISODate();
let role = "CLINIC_ADMIN";
vi.mock("../../contexts/ClinicContext", () => ({
  useClinic: () => ({
    clinic: { id: "clinic-a", timezone: "Europe/Moscow" },
    access: { role },
  }),
}));
vi.mock("../../services/api", () => ({
  adminPath: (id, path) => "/admin/clinics/" + id + "/" + path,
  api: { get: vi.fn(), post: vi.fn(), patch: vi.fn() },
}));
afterEach(() => {
  cleanup();
  vi.clearAllMocks();
});
const options = async (path) =>
  path.endsWith("/options")
    ? {
        doctors: [{ id: "doc", name: { en: "Test doctor" } }],
        services: [
          {
            id: "service",
            name: { en: "Consultation" },
            price_rub: 2000,
            doctor_ids: ["doc"],
          },
        ],
      }
    : path.endsWith("/patients")
      ? {
          items: [
            { id: "patient", full_name: "Test patient", phone: "+70000000000" },
          ],
        }
      : [];
const view = (prefill) =>
  render(
    <QueryClientProvider client={new QueryClient()}>
      <LocaleProvider>
        <ToastProvider>
          <BookingForm prefill={prefill} onDone={() => {}} />
        </ToastProvider>
      </LocaleProvider>
    </QueryClientProvider>,
  );
it("lets an administrator book outside the schedule at an exact clinic-local time", async () => {
  localStorage.setItem("language", "en");
  role = "CLINIC_ADMIN";
  api.get.mockImplementation(options);
  api.post.mockResolvedValue({ id: "created" });
  view({ doctor_id: "doc", date: day, time: "03:00", override: true });
  await screen.findByLabelText("Patient");
  fireEvent.change(screen.getByLabelText("Patient"), {
    target: { value: "patient" },
  });
  fireEvent.change(screen.getByLabelText("Service"), {
    target: { value: "service" },
  });
  expect(screen.getByLabelText(/Book outside the schedule/).checked).toBe(true);
  expect(api.get.mock.calls.some(([p]) => p.endsWith("/availability"))).toBe(
    false,
  );
  fireEvent.click(screen.getByRole("button", { name: "Create appointment" }));
  await waitFor(() =>
    expect(api.post).toHaveBeenCalledWith(
      "/admin/clinics/clinic-a/appointments",
      {
        patient_id: "patient",
        doctor_id: "doc",
        service_id: "service",
        starts_at: `${day}T00:00:00Z`,
        override: true,
      },
    ),
  );
});
it("never offers outside-schedule booking to reception", async () => {
  localStorage.setItem("language", "en");
  role = "RECEPTIONIST";
  api.get.mockImplementation(options);
  view({ doctor_id: "doc", date: day, time: "03:00", override: true });
  await screen.findByLabelText("Patient");
  expect(screen.queryByLabelText(/Book outside the schedule/)).toBeNull();
});

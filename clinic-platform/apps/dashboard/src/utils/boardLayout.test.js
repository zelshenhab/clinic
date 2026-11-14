import { it, expect } from "vitest";
import { buildRow, hourRange, subtract, label } from "./boardLayout";
const zone = "Europe/Moscow";
it("subtracts breaks, blocks and active appointments to find free time", () => {
  const row = buildRow(
    {
      shifts: [
        {
          start: "09:00",
          end: "18:00",
          breaks: [{ start: "13:00", end: "14:00" }],
        },
      ],
      exceptions: [
        {
          starts_at: "2026-11-16T16:00:00+03:00",
          ends_at: "2026-11-16T18:00:00+03:00",
          available: false,
        },
      ],
      appointments: [
        {
          id: "a",
          status: "confirmed",
          starts_at: "2026-11-16T10:00:00+03:00",
          ends_at: "2026-11-16T10:30:00+03:00",
        },
        {
          id: "b",
          status: "completed",
          starts_at: "2026-11-16T11:00:00+03:00",
          ends_at: "2026-11-16T11:30:00+03:00",
        },
      ],
    },
    "2026-11-16",
    zone,
  );
  expect(row.free.map((f) => [label(f.start), label(f.end)])).toEqual([
    ["09:00", "10:00"],
    ["10:30", "11:00"],
    ["11:30", "13:00"],
    ["14:00", "16:00"],
  ]);
  expect(row.appointments).toHaveLength(2);
  expect(row.blocks[0]).toEqual({ start: 960, end: 1080 });
});
it("handles midnight shifts, extra availability and short gaps", () => {
  const row = buildRow(
    {
      shifts: [{ start: "20:00", end: "24:00", breaks: [] }],
      exceptions: [
        {
          starts_at: "2026-11-16T07:00:00+03:00",
          ends_at: "2026-11-16T08:00:00+03:00",
          available: true,
        },
      ],
      appointments: [
        {
          id: "a",
          status: "pending",
          starts_at: "2026-11-16T20:10:00+03:00",
          ends_at: "2026-11-16T23:55:00+03:00",
        },
      ],
    },
    "2026-11-16",
    zone,
  );
  expect(row.free.map((f) => [label(f.start), label(f.end)])).toEqual([
    ["07:00", "08:00"],
  ]);
  expect(hourRange([row])).toEqual([7 * 60, 1440]);
  expect(subtract([{ start: 0, end: 60 }], [{ start: 0, end: 60 }])).toEqual(
    [],
  );
});
it("hides free time that has already passed today", () => {
  const row = buildRow(
    {
      shifts: [{ start: "09:00", end: "12:00", breaks: [] }],
      exceptions: [],
      appointments: [],
    },
    "2026-11-16",
    zone,
    15,
    10 * 60 + 20,
  );
  expect(row.free.map((f) => [label(f.start), label(f.end)])).toEqual([
    ["10:20", "12:00"],
  ]);
});

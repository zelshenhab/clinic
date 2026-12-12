// @vitest-environment jsdom
import { render, screen, fireEvent, cleanup } from "@testing-library/react";
import { it, expect, vi, afterEach } from "vitest";
import { useState } from "react";
import { ErrorBoundary, AppCrashScreen } from "./ErrorBoundary";

afterEach(cleanup);

function Bomb({ explode }) {
  if (explode) throw new Error("boom");
  return <p>fine</p>;
}

it("shows a fallback instead of a blank page and can recover", () => {
  const spy = vi.spyOn(console, "error").mockImplementation(() => {});
  function Host() {
    const [explode, setExplode] = useState(true);
    return (
      <ErrorBoundary
        fallback={(reset) => (
          <button
            onClick={() => {
              setExplode(false);
              reset();
            }}
          >
            retry
          </button>
        )}
      >
        <Bomb explode={explode} />
      </ErrorBoundary>
    );
  }
  render(<Host />);
  fireEvent.click(screen.getByText("retry"));
  expect(screen.getByText("fine")).toBeTruthy();
  spy.mockRestore();
});

it("last-resort screen offers a reload", () => {
  render(<AppCrashScreen />);
  expect(screen.getByRole("alert")).toBeTruthy();
  expect(screen.getByRole("button", { name: /Reload/ })).toBeTruthy();
});

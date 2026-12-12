import { Component } from "react";

/**
 * Catches render errors so a broken component never turns the whole
 * dashboard into a blank page. `fallback` receives a `reset` callback.
 */
export class ErrorBoundary extends Component {
  state = { failed: false };

  static getDerivedStateFromError() {
    return { failed: true };
  }

  componentDidCatch(error) {
    // No patient data or stack traces leave the browser console.
    console.error("dashboard_render_error", error?.name ?? "Error");
  }

  reset = () => this.setState({ failed: false });

  render() {
    if (!this.state.failed) return this.props.children;
    return this.props.fallback(this.reset);
  }
}

/** Last-resort screen used above every provider; it must not use context. */
export function AppCrashScreen() {
  return (
    <main className="login-form-panel">
      <div className="failure" role="alert">
        <div>
          <h3>Что-то пошло не так · Something went wrong</h3>
          <p>
            Обновите страницу, чтобы продолжить. · Reload the page to
            continue.
          </p>
          <button
            className="button"
            type="button"
            onClick={() => window.location.reload()}
          >
            Обновить · Reload
          </button>
        </div>
      </div>
    </main>
  );
}

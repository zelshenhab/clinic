import React from "react";
import { createRoot } from "react-dom/client";
import App from "./app/App";
import { ErrorBoundary, AppCrashScreen } from "./components/ErrorBoundary";
import "./style.css";
createRoot(document.getElementById("root")).render(
  <React.StrictMode>
    <ErrorBoundary fallback={() => <AppCrashScreen />}>
      <App />
    </ErrorBoundary>
  </React.StrictMode>,
);

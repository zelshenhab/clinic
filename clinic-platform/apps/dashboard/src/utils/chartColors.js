// Chart colours match the status chips and the patient app palette.
export const BRAND = "#1F66E5";
const STATUS = {
  confirmed: "#17924A",
  pending: "#F59E0B",
  completed: "#1F66E5",
  cancelled: "#E0465A",
  no_show: "#7448D8",
};
const FALLBACK = ["#0FA89A", "#4652E0", "#D1437F", "#4A5A75"];
export const statusColor = (status, i = 0) =>
  STATUS[status] || FALLBACK[i % FALLBACK.length];

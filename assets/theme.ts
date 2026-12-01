// Light and dark themes. The page follows the system until someone presses the toggle;
// their choice is stored and applied before first paint by the script in head.astral.
// CSS renders the colours and the toggle's icon from `data-theme` on <html>.

type Theme = "light" | "dark";

const root = document.documentElement;
const systemDark = matchMedia("(prefers-color-scheme: dark)");
const toggles = [...document.querySelectorAll<HTMLButtonElement>("[data-theme-toggle]")];

const current = (): Theme =>
  root.dataset.theme === "light" || root.dataset.theme === "dark"
    ? root.dataset.theme
    : systemDark.matches
      ? "dark"
      : "light";

function label() {
  const text = `Switch to ${current() === "dark" ? "light" : "dark"} theme`;
  for (const button of toggles) {
    button.setAttribute("aria-label", text);
    button.title = text;
  }
}

for (const button of toggles) {
  button.addEventListener("click", () => {
    const next: Theme = current() === "dark" ? "light" : "dark";
    root.dataset.theme = next;
    try {
      localStorage.setItem("theme", next);
    } catch {
      // Storage can be unavailable; the choice then lasts for this page only.
    }
    label();
  });
}

systemDark.addEventListener("change", label);
label();

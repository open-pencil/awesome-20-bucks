import "./theme";

// Notes open on hover where the browser lacks interest invokers (`interestfor`), which
// open them natively; click and tap already work everywhere through `popovertarget`.
if (!("interestForElement" in HTMLButtonElement.prototype)) {
  for (const button of document.querySelectorAll<HTMLButtonElement>("[interestfor]")) {
    const note = document.getElementById(button.getAttribute("interestfor") ?? "");
    if (!note) continue;

    let closing = 0;
    const show = () => {
      clearTimeout(closing);
      if (!note.matches(":popover-open")) note.showPopover({ source: button });
    };
    const hide = () => {
      closing = window.setTimeout(() => {
        if (note.matches(":popover-open")) note.hidePopover();
      }, 150);
    };

    for (const target of [button, note]) {
      target.addEventListener("pointerenter", (event) => event.pointerType === "mouse" && show());
      target.addEventListener("pointerleave", (event) => event.pointerType === "mouse" && hide());
    }
  }
}

// Copy buttons: data-copy names the element whose text goes to the clipboard, and the
// button carries data-copied for two seconds so its label can say so.
for (const button of document.querySelectorAll<HTMLButtonElement>("[data-copy]")) {
  button.addEventListener("click", async () => {
    const source = document.getElementById(button.dataset.copy ?? "");
    if (!source) return;
    try {
      await navigator.clipboard.writeText(source.textContent?.trim() ?? "");
      button.toggleAttribute("data-copied", true);
      setTimeout(() => button.removeAttribute("data-copied"), 2000);
    } catch {
      getSelection()?.selectAllChildren(source);
    }
  });
}

// Sort the market map by any column header. Rows carry their sort keys in data-*
// attributes, so the table stays plain server-rendered HTML without this script.

type Direction = "ascending" | "descending";

const table = document.querySelector<HTMLTableElement>("[data-market]");
const body = table?.tBodies[0];

if (table && body) {
  for (const header of table.querySelectorAll<HTMLTableCellElement>("th[data-sort]")) {
    header.querySelector("button")?.addEventListener("click", () => sort(header));
  }

  function sort(header: HTMLTableCellElement) {
    const key = header.dataset.sort ?? "";
    // A first click uses the column's natural order (data-order, else descending);
    // later clicks flip it.
    const current = header.getAttribute("aria-sort");
    const direction: Direction = current
      ? current === "descending" ? "ascending" : "descending"
      : ((header.dataset.order as Direction | undefined) ?? "descending");

    for (const other of table!.querySelectorAll("th[aria-sort]")) other.removeAttribute("aria-sort");
    header.setAttribute("aria-sort", direction);

    const rows = [...body!.rows];
    const ours = rows.filter((row) => row.hasAttribute("data-ours"));
    const theirs = rows.filter((row) => !row.hasAttribute("data-ours"));
    const sign = direction === "ascending" ? 1 : -1;

    theirs.sort((a, b) => compare(a.dataset[key] ?? "", b.dataset[key] ?? "", sign));

    const update = () => body!.replaceChildren(...ours, ...theirs);
    if (document.startViewTransition && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
      document.startViewTransition(update);
    } else {
      update();
    }
  }
}

// Numbers compare as numbers and text by locale; unknown values ("") sort last either way.
function compare(a: string, b: string, sign: number): number {
  if (a === "" || b === "") return a === b ? 0 : a === "" ? 1 : -1;
  const [x, y] = [Number(a), Number(b)];
  return sign * (Number.isNaN(x) || Number.isNaN(y) ? a.localeCompare(b) : x - y);
}

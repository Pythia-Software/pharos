// A page nobody has looked at for a few minutes stops asking for data on its
// own: every answer costs the service a query, and during indexing each is
// out of date again before anyone sees it. "Looked at" is shown and in the
// focused window. What was held back is asked for once when they return.
export const pageIdleAfter = 3 * 60_000;
const refreshEvents = ["pharos:usage-refresh", "pharos:data-refresh"];

type IdleWindow = Pick<Window, "addEventListener" | "removeEventListener" | "dispatchEvent"> & { document: Pick<Document, "hidden" | "hasFocus" | "addEventListener" | "removeEventListener"> };

export type PageIdle = { idle: () => boolean; stop: () => void };

// Tracks when the page was last looked at, and holds automatic refreshes
// (refreshEvents) dispatched while it is idle until it is looked at again:
// one of each kind then, however many were held.
export function watchPageIdle(target: IdleWindow, now: () => number = Date.now): PageIdle {
  const looking = () => !target.document.hidden && target.document.hasFocus();
  let away: number | null = looking() ? null : now();
  const held = new Map<string, unknown>();
  const idle = () => away !== null && now() - away >= pageIdleAfter;
  const look = () => {
    if (!looking()) { away ??= now(); return; }
    away = null;
    const events = [...held]; held.clear();
    for (const [key, detail] of events) target.dispatchEvent(new CustomEvent(key.slice(0, key.indexOf("\n")), { detail }));
  };
  const hold = (event: Event) => {
    if (!idle()) return;
    const detail = (event as CustomEvent<unknown>).detail;
    event.stopImmediatePropagation();
    held.set(`${event.type}\n${typeof detail === "string" ? detail : ""}`, detail);
  };
  // Capturing listeners on the window run before every other listener.
  for (const type of refreshEvents) target.addEventListener(type, hold, true);
  for (const type of ["focus", "blur"]) target.addEventListener(type, look);
  target.document.addEventListener("visibilitychange", look);
  return { idle, stop() {
    for (const type of refreshEvents) target.removeEventListener(type, hold, true);
    for (const type of ["focus", "blur"]) target.removeEventListener(type, look);
    target.document.removeEventListener("visibilitychange", look);
  } };
}

let page: PageIdle | undefined;
// The one watcher for this page, also read by the classic scripts.
export function startPageIdle(): PageIdle {
  page ??= watchPageIdle(window);
  (window as unknown as { pharosPageIdle?: () => boolean }).pharosPageIdle = page.idle;
  return page;
}
export const pageIdle = () => page?.idle() ?? false;

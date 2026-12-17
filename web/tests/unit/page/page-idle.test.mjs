import test from "node:test";
import assert from "node:assert/strict";
import { pageIdleAfter, watchPageIdle } from "../../../src/page-idle";

function page() {
  const target = new EventTarget(), document = new EventTarget();
  let hidden = false, focused = true, clock = 0;
  Object.defineProperty(document, "hidden", { get: () => hidden });
  document.hasFocus = () => focused;
  target.document = document;
  return { target, now: () => clock, pass(ms) { clock += ms; },
    blur() { focused = false; target.dispatchEvent(new Event("blur")); },
    focus() { focused = true; target.dispatchEvent(new Event("focus")); },
    hide(value) { hidden = value; document.dispatchEvent(new Event("visibilitychange")); } };
}

test("a page nobody has looked at for a while holds automatic refreshes until they return", () => {
  const p = page(), watch = watchPageIdle(p.target, p.now), heard = [];
  for (const type of ["pharos:data-refresh", "pharos:usage-refresh"]) p.target.addEventListener(type, event => heard.push(`${type}:${event.detail ?? ""}`));
  const sync = () => p.target.dispatchEvent(new CustomEvent("pharos:data-refresh", { detail: "sync" }));
  sync();
  p.blur(); p.pass(pageIdleAfter - 1); sync();
  assert.deepEqual(heard, ["pharos:data-refresh:sync", "pharos:data-refresh:sync"], "a page left a moment ago still refreshes");
  assert.equal(watch.idle(), false);
  p.pass(1);
  assert.equal(watch.idle(), true);
  sync(); sync(); p.target.dispatchEvent(new CustomEvent("pharos:data-refresh", { detail: "usage" })); p.target.dispatchEvent(new Event("pharos:usage-refresh"));
  assert.equal(heard.length, 2, "an idle page asks for nothing");
  p.focus();
  assert.deepEqual(heard.slice(2), ["pharos:data-refresh:sync", "pharos:data-refresh:usage", "pharos:usage-refresh:"], "each held refresh happens once on return");
  assert.equal(watch.idle(), false);
  p.hide(true); p.pass(pageIdleAfter); sync(); p.hide(false);
  assert.equal(heard.length, 6, "a hidden page is idle the same way");
  watch.stop(); p.blur(); p.pass(pageIdleAfter); sync();
  assert.equal(heard.length, 7, "a stopped watcher holds nothing");
});

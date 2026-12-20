"use strict";
const items = new Map(),
  menu = $("menu"),
  ghost = $("ghost");
menu.tabIndex = -1;
let mode = "",
  tab = "",
  state = {},
  selected,
  rotated,
  drag,
  pending,
  feedback = "",
  previous = "",
  review = "";
const entries = () => state.storage?.entries ?? [];
const current = () => entries().find((item) => item.id === selected);
const info = (item) =>
  items.get(item?.kind) ?? {
    name: item?.kind || "Unknown",
    width: 1,
    height: 1,
  };
const dimensions = (item, turn) =>
  turn
    ? [info(item).height, info(item).width]
    : [info(item).width, info(item).height];
function button(label, fn, disabled = false) {
  const b = make("button", label);
  b.type = "button";
  b.disabled = !!disabled;
  b.onclick = fn;
  return b;
}
function row(...nodes) {
  const r = make("div", null, "row");
  r.append(...nodes);
  return r;
}
function image(item) {
  const el = make("img");
  el.alt = "";
  el.draggable = false;
  ui.thumbnail(info(item).model).then((url) => {
    if (url) el.src = url;
    else el.hidden = true;
  });
  return el;
}
function closeMenu() {
  ui.send("menu.close", {});
}
function reset() {
  selected = null;
  rotated = false;
  review = feedback = "";
  endDrag();
}
function awaitResult(requestId) {
  clearTimeout(pending?.timer);
  pending = {
    requestId,
    timer: setTimeout(() => {
      if (pending?.requestId !== requestId) return;
      feedback = "Outcome unknown. Refreshing…";
      pending.unknown = true;
      invalidateLedger();
      ui.send("action.refresh", { requestId });
      render();
    }, 8000),
  };
}
function request(name, data) {
  if (!mode || pending) return;
  const requestId = ui.nextId();
  awaitResult(requestId);
  feedback = review = "";
  ui.send(name, { ...data, requestId });
  render();
}
function result(r) {
  if (pending?.requestId !== r.requestId) return;
  clearTimeout(pending.timer);
  pending = null;
  if (r.ok) reset();
  feedback = r.reason || "";
  if (r.ok && r.reason && tab === "auction") invalidateLedger();
  render();
}
ui.receive("inventory.result", result);
ui.receive("action.result", result);
ui.receive("catalog", (list) => {
  for (const item of list) items.set(item.kind, item);
  if (mode) render();
});
ui.receive("menu", ({ name }) => {
  if (mode === name) return;
  mode = name;
  tab = "pack";
  state = {};
  previous = "";
  invalidateLedger();
  clearTimeout(pending?.timer);
  pending = null;
  reset();
  menu.hidden = !mode;
  $("hud").hidden = !!mode;
  if (mode) render();
  else menu.replaceChildren();
});
ui.receive("inventory", (next) => {
  const { revision, ...layout } = next;
  if (revision <= state.revision) return;
  if (state.revision && revision !== state.revision + 1) {
    state.revision = 0;
    ui.send("screen.ready", {});
    return;
  }
  state.revision = revision;
  if (pending?.unknown && !next.pending) {
    pending = null;
    previous = "";
    feedback = "Outcome unknown. Check the refreshed inventory and listings.";
  }
  const signature = JSON.stringify(layout);
  if (signature === previous) return;
  previous = signature;
  const before = state;
  state = next;
  if (next.pending && !pending) awaitResult(next.pending);
  if (mode === "inventory" && state.data.peer) tab = "trade";
  if (tab === "trade" && !state.data.peer) tab = "pack";
  if (before.data?.version !== state.data.version) review = "";
  const oldItem = before.storage?.entries?.find((item) => item.id === selected);
  if (
    selected &&
    (!current() ||
      oldItem?.kind !== current().kind ||
      oldItem?.slot !== current().slot)
  )
    reset();
  if (drag && JSON.stringify(before.storage) !== JSON.stringify(state.storage))
    endDrag();
  if (!drag && mode) render();
});

function render() {
  if (!mode) return;
  const focus = document.activeElement,
    scroll = menu.querySelector("article")?.scrollTop ?? 0;
  const index = [...menu.querySelectorAll("button,input")].indexOf(focus);
  const content = make("article");
  content.className = mode + " " + tab;
  const header = make("header");
  header.append(button("Close", closeMenu));
  content.append(header);
  ui.portrait(null);
  if (mode === "loot") loot(content, header);
  else if (mode === "inventory") inventory(content, header);
  else special(content, header);
  const message = make(
    "output",
    feedback ||
      (pending ? "Waiting for confirmation…" : state.loot?.feedback || ""),
  );
  message.setAttribute("aria-live", "polite");
  if (pending?.unknown)
    content.append(
      button("Refresh again", () =>
        ui.send("action.refresh", { requestId: pending.requestId }),
      ),
    );
  content.append(message);
  menu.replaceChildren(content);
  content.scrollTop = scroll;
  if (index >= 0)
    content
      .querySelectorAll("button,input")
      [index]?.focus({ preventScroll: true });
}
function loot(content, header) {
  const l = state.loot;
  header.prepend(make("h2", l?.title || "Searching…"));
  if (!l || l.loading) return;
  if (!l.entries.length) content.append(make("p", "Empty"));
  for (const entry of l.entries) {
    const b = button(
      info(entry).name,
      () => request("loot.take", { id: entry.id }),
      pending,
    );
    b.prepend(image(entry));
    b.className = "take";
    content.append(b);
  }
  content.append(
    row(
      button(
        "[F] Take all",
        () => request("loot.take", { id: "all" }),
        pending || !l.entries.length,
      ),
      button("Inventory", () => ui.send("inventory.open", {}), pending),
      make("small", l.seconds > 0 ? l.seconds + " s" : ""),
    ),
  );
}
function select(item) {
  if (pending || state.storage.locked) return;
  if (selected === item.id) reset();
  else {
    selected = item.id;
    rotated = !!item.rotated;
    review = feedback = "";
  }
  render();
}
function move(slot, x = 0, y = 0) {
  if (!current() || tab !== "pack" || pending || state.storage.locked) return;
  request("inventory.move", { itemId: selected, slot, x, y, rotated });
}
function tile(item) {
  const data = info(item);
  const node = button("", () => select(item), pending || state.storage.locked);
  node.className = "item " + data.rarity;
  node.classList.toggle("selected", item.id === selected);
  node.classList.toggle("turned", !!item.rotated);
  node.title = [
    data.name,
    data.rarity,
    data.armor ? "+" + data.armor + " armor" : "",
    data.rows ? data.rows * state.profile.layout.pack_width + " cells" : "",
  ]
    .filter(Boolean)
    .join(" · ");
  node.setAttribute("aria-label", node.title);
  node.append(image(item), make("small", data.name));
  if (tab === "trade")
    node.classList.toggle(
      "offered",
      Array.from(
        { length: 6 },
        (_, i) => state.data["item" + (i + 1)],
      ).includes(item.id),
    );
  node.onpointerdown = (e) => {
    if (tab !== "pack" || node.disabled || e.button !== 0) return;
    const box = node.getBoundingClientRect(),
      [w, h] = dimensions(item, item.rotated);
    drag = {
      item,
      x: e.clientX,
      y: e.clientY,
      node,
      dx: Math.floor((w * (e.clientX - box.x)) / box.width),
      dy: Math.floor((h * (e.clientY - box.y)) / box.height),
    };
    node.setPointerCapture(e.pointerId);
  };
  return node;
}
function grid(slot, cols, rows) {
  const box = make("div", null, "grid");
  box.dataset.slot = slot;
  box.dataset.cols = cols;
  box.dataset.rows = rows;
  box.style.gridTemplateColumns = "repeat(" + cols + ",var(--cell))";
  box.style.gridTemplateRows = "repeat(" + rows + ",var(--cell))";
  for (let y = 0; y < rows; y++)
    for (let x = 0; x < cols; x++) {
      const cell = button(
        "",
        () => move(slot, x, y),
        !selected || tab !== "pack",
      );
      cell.setAttribute("aria-label", slot + " " + (x + 1) + ", " + (y + 1));
      cell.style.gridArea = y + 1 + " / " + (x + 1);
      box.append(cell);
    }
  for (const item of entries().filter((i) => i.slot === slot)) {
    const node = tile(item),
      [w, h] = dimensions(item, item.rotated);
    node.style.gridArea =
      item.y + 1 + " / " + (item.x + 1) + " / span " + h + " / span " + w;
    box.append(node);
  }
  return box;
}
function equipment(layout) {
  const box = make("section", null, "equipment");
  for (const slot of layout.slots) {
    const label = layout.labels?.[slot] || slot;
    const item = entries().find((i) => i.slot === slot);
    const target = make("div", null, "slot " + slot);
    target.dataset.slot = slot;
    target.append(
      make("small", label),
      item ? tile(item) : button("+", () => move(slot), !selected),
    );
    box.append(target);
  }
  return box;
}
function bags(layout) {
  const box = make("section");
  const bag = entries().find((i) => i.slot === layout.pack_slot);
  box.append(
    make("h3", "Pockets"),
    grid("pockets", ...layout.pockets),
    make("h3", "Backpack"),
  );
  box.append(
    bag
      ? grid("pack", layout.pack_width, info(bag).rows)
      : make("p", "Equip a backpack to add space."),
  );
  return box;
}
function actions() {
  const item = current();
  if (state.storage.locked) return make("p", "Storage locked");
  if (!item)
    return make("small", "Select or drag an item · R to rotate · Esc to close");
  const data = info(item);
  const bar = row(
    make("strong", data.name),
    make("small", dimensions(item, rotated).join(" × ")),
    button("Clear", () => {
      reset();
      render();
    }),
  );
  if (tab === "pack") {
    bar.append(button("Rotate [R]", turn, pending));
    if (data.slot && item.slot !== data.slot)
      bar.append(button("Equip", () => move(data.slot), pending));
  }
  return bar;
}
function endDrag() {
  drag = null;
  ghost.hidden = true;
  ghost.replaceChildren();
}
function turn() {
  if (!current() || tab !== "pack" || pending) return;
  rotated = !rotated;
  if (drag?.active) hover(drag.last);
  else render();
}
function hover(e) {
  drag.last = e;
  const { item, dx, dy } = drag;
  const [w, h] = dimensions(item, rotated);
  let left = e.clientX + 10,
    top = e.clientY + 10,
    size = 42;
  const target = document
    .elementFromPoint(e.clientX, e.clientY)
    ?.closest("[data-slot]");
  const slot = target?.dataset.slot;
  let x = 0,
    y = 0,
    valid = slot && slot === info(item).slot;
  if (target?.classList.contains("grid")) {
    const box = target.getBoundingClientRect();
    size = box.width / target.dataset.cols;
    const same = rotated === !!item.rotated;
    x =
      Math.floor((e.clientX - box.left) / size) -
      (same ? dx : rotated ? w - 1 - dy : dy);
    y =
      Math.floor((e.clientY - box.top) / size) -
      (same ? dy : rotated ? dx : h - 1 - dx);
    left = box.left + x * size;
    top = box.top + y * size;
    valid =
      x >= 0 &&
      y >= 0 &&
      x + w <= target.dataset.cols &&
      y + h <= target.dataset.rows &&
      !entries().some((other) => {
        if (other.id === item.id || other.slot !== slot) return false;
        const [a, b] = dimensions(other, other.rotated);
        return (
          x < other.x + a &&
          x + w > other.x &&
          y < other.y + b &&
          y + h > other.y
        );
      });
  }
  drag.drop = valid ? [slot, x, y] : null;
  ghost.classList.toggle("invalid", !valid);
  ghost.classList.toggle("turned", rotated);
  Object.assign(ghost.style, {
    left: left + "px",
    top: top + "px",
    width: w * size + "px",
    height: h * size + "px",
  });
}
addEventListener("pointermove", (e) => {
  if (!drag) return;
  if (!drag.active) {
    if (Math.hypot(e.clientX - drag.x, e.clientY - drag.y) < 4) return;
    drag.active = true;
    if (selected !== drag.item.id) rotated = !!drag.item.rotated;
    selected = drag.item.id;
    ghost.append(image(drag.item));
    ghost.hidden = false;
  }
  hover(e);
});
addEventListener("pointerup", (e) => {
  if (!drag) return;
  const active = drag.active;
  if (active) hover(e);
  const drop = drag.drop;
  endDrag();
  if (active) {
    if (drop) move(...drop);
    else {
      feedback = "Choose a free space or matching slot.";
      render();
    }
  }
});
addEventListener("pointercancel", endDrag);
addEventListener("blur", endDrag);
addEventListener("keydown", (e) => {
  if (!mode || e.repeat) return;
  if (e.key === "Escape") {
    if (drag) {
      endDrag();
      render();
    } else closeMenu();
  }
  if (e.target.matches?.("input")) return;
  if (e.code === "KeyR") turn();
  if (mode === "loot" && e.code === "KeyF") request("loot.take", { id: "all" });
  if (
    e.key === "Tab" &&
    !e.shiftKey &&
    (drag || e.target === menu || e.target === document.body || e.ctrlKey)
  ) {
    e.preventDefault();
    if (mode !== "loot") closeMenu();
    else if (!pending) ui.send("inventory.open", {});
  }
});

"use strict";
let hud = {},
  recipes = {},
  ledger,
  page = 0,
  mine = false,
  amount = "",
  answer = "",
  lastQuest = "",
  paid = "";
function invalidateLedger() {
  ledger = null;
}
function money(total) {
  const box = make("span", null, "money");
  for (const [type, n] of [
    ["gold", Math.floor(total / 10000)],
    ["silver", Math.floor(total / 100) % 100],
    ["copper", total % 100],
  ]) {
    if (n || (!total && type === "copper")) box.append(make("span", n, type));
  }
  box.title = total + " copper";
  return box;
}
const balance = () => hud.gold * 10000 + hud.silver * 100 + hud.copper;
function quest(job, compact) {
  const box = make("section", null, "quest");
  const bar = make("progress");
  bar.max = job.goal;
  bar.value = job.count;
  bar.setAttribute("aria-label", job.title);
  box.append(
    row(make("strong", job.title), make("span", job.count + " / " + job.goal)),
    bar,
  );
  if (!compact)
    box.append(
      row(
        money(job.reward),
        job.count >= job.goal
          ? make("span", "Complete")
          : button(
              job.tracked ? "Untrack" : "Track",
              () => request("quest.track", { key: job.key }),
              pending,
            ),
      ),
    );
  return box;
}
let rewardTimer;
ui.receive("reward", ({ key }) => {
  const job = hud.quests?.find((j) => j.key === key);
  if (!job) return;
  paid = job.title + " complete   ·   " + job.reward + " copper";
  clearTimeout(rewardTimer);
  rewardTimer = setTimeout(() => (paid = ""), 3000);
});
ui.receive("hud", (h) => {
  const old = hud;
  hud = h;
  text("level", h.level);
  text("hp", h.hp + " / " + h.maxHp);
  meter("health", h.hp, h.maxHp);
  meter("xp", h.xp, h.goal);
  $("health").style.accentColor = h.hp <= h.maxHp * 0.3 ? "#f47663" : "#92c5b7";
  $("aim").hidden = !h.aiming;
  text("area", h.area || "Wilderness");
  text(
    "camp",
    [
      h.hunts != null ? "Boars hunted   " + h.hunts : "",
      h.jerky ? "[H] Jerky   ×" + h.jerky : "",
    ]
      .filter(Boolean)
      .join("\n"),
  );
  text("prompt", h.prompt ? "[F]   " + h.prompt : "");
  text(
    "message",
    paid ||
      (h.invitation
        ? "Trade invitation from " + h.invitation + "   [Tab]"
        : h.message),
  );
  const key = JSON.stringify([h.quests, balance(), h.dialogue]);
  if (key !== lastQuest) {
    lastQuest = key;
    $("purse").replaceChildren(money(balance()));
    $("quests").replaceChildren(
      ...h.quests
        .filter((q) => q.tracked && q.count < q.goal)
        .map((q) => quest(q, true)),
    );
    if (old.dialogue?.id !== h.dialogue?.id) answer = "";
    if (mode && !drag) render();
  }
});
ui.receive("minimap", (m) => {
  const map = $("land"),
    field = $("field");
  const place = (el, x, z) => {
    el.style.left = 50 + (x * 100) / 60 + "%";
    el.style.top = 50 + (z * 100) / 60 + "%";
  };
  place(field, -m.x, -m.z);
  field.style.setProperty("--grid", 1000 / (2 * m.limit) + "%");
  field.style.width = field.style.height = (m.limit * 100) / 30 + "%";
  $("arrow").style.transform = "translate(-50%,-50%) rotate(" + -m.yaw + "rad)";
  const markers = [...m.markers];
  if (m.town) {
    const dx = m.town.x - m.x,
      dz = m.town.z - m.z,
      k = Math.min(1, 26 / Math.max(1, Math.hypot(dx, dz)));
    markers.unshift({
      x: m.x + dx * k,
      z: m.z + dz * k,
      icon: "inn",
      radius: k === 1 ? m.radius : 0,
    });
  }
  let index = 0;
  for (const a of markers) {
    const dx = a.x - m.x,
      dz = a.z - m.z;
    if (
      Math.hypot(dx, dz) > 29 ||
      !["inn", "forge", "portal", "npc", "paw"].includes(a.icon)
    )
      continue;
    const icon = map.children[index] || map.appendChild(make("i"));
    index++;
    place(icon, dx, dz);
    icon.className = a.icon;
    icon.style.maskImage = a.radius
      ? "none"
      : "url(" + ui.asset("assets/" + a.icon + ".svg") + ")";
    icon.style.width = icon.style.height = a.radius
      ? (a.radius * 100) / 30 + "%"
      : "9%";
  }
  while (map.children.length > index) map.lastElementChild.remove();
});
ui.receive("recipes", (data) => {
  recipes = data;
  if (mode === "workshop") render();
});
ui.receive("invite", (r) => {
  feedback = r.reason;
  if (mode) render();
});
ui.receive("ledger", (r) => {
  if (mode !== "inventory") return;
  ledger = r.rows;
  page = r.page;
  mine = r.mine;
  render();
});
function special(content, header) {
  if (mode === "conversation") {
    const npc = hud.dialogue;
    if (!npc) return;
    header.prepend(make("h2", npc.title));
    content.append(make("p", answer || npc.greeting));
    for (const choice of npc.choices)
      content.append(
        button(choice.title, () => {
          answer = choice.reply;
          render();
        }),
      );
    return;
  }
  const station = state.data?.station;
  if (!station) return;
  const inn = station === "inn",
    salvage = !inn && tab === "salvage";
  header.prepend(make("h2", inn ? "The inn" : "Forge"));
  if (!inn)
    header.insertBefore(
      row(
        button("Craft", () => change("craft"), salvage === false),
        button("Salvage", () => change("salvage"), salvage),
      ),
      header.lastChild,
    );
  const counts = state.profile.counts;
  for (const recipe of recipes[salvage ? "salvage" : station] ?? []) {
    const count =
      (counts[recipe.id] || 0) -
      (state.equipped[recipe.slot] === recipe.id ? 1 : 0);
    if (salvage && count < 1) continue;
    const costs = [
      [recipe.material, recipe.amount],
      [recipe.secondary, recipe.extra],
    ].filter(([id]) => id);
    const detail = salvage
      ? "Yield   1 " + recipe.yieldKind
      : costs
          .map(([id, n]) => id + " " + (counts[id] || 0) + "/" + n)
          .join("   ·   ");
    const ready = salvage
      ? recipe.id !== "sword" || counts.sword > 1
      : costs.every(([id, n]) => (counts[id] || 0) >= n);
    const caption = salvage
      ? !ready
        ? "Protected"
        : review === recipe.id
          ? "Confirm"
          : "Salvage"
      : inn
        ? "Cook"
        : "Craft";
    const line = row(
      image({ kind: recipe.id }),
      make("span", recipe.label + (salvage ? " ×" + count : "")),
      make("small", detail),
      button(
        caption,
        () => {
          if (salvage && review !== recipe.id) {
            review = recipe.id;
            render();
            return;
          }
          request("workshop.make", { id: recipe.id, salvage });
        },
        pending || !ready,
      ),
    );
    content.append(line);
  }
}
function change(next) {
  if (pending) return;
  reset();
  tab = next;
  amount = "";
  if (tab === "auction") browse(0, false);
  else render();
}
function browse(n, own) {
  if (pending) return;
  invalidateLedger();
  page = n;
  mine = own;
  request("exchange", { op: "browse", page, mine });
}
function auction(content) {
  content.append(
    row(
      button("Public", () => browse(0, false), pending),
      button("My listings", () => browse(0, true), pending),
      button("Refresh", () => browse(page, mine), pending),
      button("‹", () => browse(page - 1, mine), pending || !page),
      make("span", "Page " + (page + 1)),
      button("›", () => browse(page + 1, mine), pending || !ledger?.length),
    ),
  );
  if (!ledger)
    return content.append(
      make(
        "p",
        pending ? "Reading the ledger…" : "Refresh to see the latest listings.",
      ),
    );
  if (!ledger.length) content.append(make("p", "No listings here."));
  for (const r of ledger) {
    const op = r.sold ? "collect" : r.mine ? "reclaim" : "buy";
    content.append(
      row(
        image(r),
        make("span", info(r).name),
        money(r.price),
        button(
          review === r.id ? "Confirm" : op,
          () => {
            if (review !== r.id) {
              review = r.id;
              render();
              return;
            }
            request("exchange", {
              op,
              record: r.id,
              price: r.price,
              kind: r.kind,
            });
          },
          pending,
        ),
      ),
    );
  }
}
function priceInput() {
  const input = make("input");
  input.type = "number";
  input.min = "0";
  input.max = "4294967295";
  input.step = "1";
  input.placeholder = "Copper";
  input.setAttribute("aria-label", "Copper");
  input.value = amount;
  input.oninput = () => {
    amount = input.value;
    review = "";
  };
  return input;
}
function trade(content) {
  const d = state.data;
  const box = make("section", null, "deal");
  const act = (op, extra = {}) =>
    request("exchange", { op, version: d.version, ...extra });
  box.append(make("h2", d.partner));
  if (!d.active) {
    box.append(
      d.incoming
        ? button("Accept trade", () => act("accept"), pending)
        : make("p", "Waiting for a reply…"),
    );
  } else {
    box.append(make("h3", "Their offer"), money(d.asking));
    for (let i = 1; i <= 6; i++)
      if (d["kind" + i])
        box.append(make("div", info({ kind: d["kind" + i] }).name));
    box.append(make("h3", "Your offer"), money(d.payment));
    for (let i = 1; i <= 6; i++) {
      const offered = entries().find((item) => item.id === d["item" + i]);
      if (offered) box.append(make("div", info(offered).name));
    }
    box.append(
      row(
        priceInput(),
        button("Set", () => act("amount", { amount: Number(amount) }), pending),
      ),
      button(
        "Add / remove selection",
        () => act("item", { itemId: selected }),
        pending || !current(),
      ),
      make("p", d.accepted ? "Partner confirmed" : "Awaiting partner"),
      button(
        d.confirmed ? "Confirmed" : "Confirm trade",
        () => act("confirm"),
        d.confirmed || pending,
      ),
    );
  }
  box.append(button("Cancel trade", () => act("cancel"), pending));
  content.append(box);
}
function portrait(layout) {
  const box = equipment(layout);
  const preview = make("div", null, "portrait");
  preview.tabIndex = 0;
  preview.setAttribute(
    "aria-label",
    "Rotate character with arrow keys or drag",
  );
  preview.onpointerdown = (e) => preview.setPointerCapture(e.pointerId);
  preview.onpointermove = (e) => {
    if (preview.hasPointerCapture(e.pointerId)) ui.rotate(e.movementX * 0.013);
  };
  preview.onkeydown = (e) => {
    if (e.key === "ArrowLeft" || e.key === "ArrowRight")
      ui.rotate(e.key === "ArrowLeft" ? -0.2 : 0.2);
  };
  box.append(preview);
  const armor = entries()
    .filter((i) => layout.slots.includes(i.slot))
    .reduce((n, i) => n + info(i).armor, 0);
  box.append(make("span", "Armor   " + armor, "armor"));
  const sync = () => {
    if (!preview.isConnected) return;
    const frame = preview.closest("article"),
      p = preview.getBoundingClientRect(),
      box = frame.getBoundingClientRect();
    frame.style.setProperty(
      "--hole",
      p.width - 2 + "px " + (p.height - 2) + "px",
    );
    frame.style.setProperty(
      "--at",
      p.left - box.left + 1 + "px " + (p.top - box.top + 1) + "px",
    );
    if (p.top >= box.top && p.bottom <= box.bottom) ui.portrait(preview);
    else {
      frame.style.setProperty("--hole", "0 0");
      ui.portrait(null);
    }
  };
  requestAnimationFrame(() => {
    if (!preview.isConnected) return;
    const frame = preview.closest("article");
    frame.onscroll = sync;
    const observer = new ResizeObserver(sync);
    observer.observe(frame);
    sync();
  });
  return box;
}
function inventory(content, header) {
  header.prepend(money(balance()));
  if (tab !== "trade") {
    for (const [id, label] of [
      ["auction", "Auction house"],
      ["quests", "Quests"],
      ["pack", "Inventory"],
    ]) {
      const b = button(label, () => change(id), pending);
      b.classList.toggle("active", tab === id);
      header.prepend(b);
    }
  }
  const layout = state.profile?.layout;
  if (!layout || !state.storage) return content.append("Opening pack…");
  if (tab === "auction") return auction(content);
  const columns = make("div", null, "columns");
  content.append(columns);
  if (tab === "quests") {
    for (const weekly of [false, true]) {
      const col = make("section");
      col.append(make("h2", weekly ? "Weekly" : "Daily"));
      for (const job of hud.quests ?? [])
        if (job.weekly === weekly) col.append(quest(job, false));
      columns.append(col);
    }
    return;
  }
  columns.append(portrait(layout), bags(layout));
  if (tab === "trade") trade(columns);
  const bar = actions(),
    item = current();
  if (tab === "pack" && item && ["pack", "pockets"].includes(item.slot)) {
    const input = priceInput();
    const list = button(
      review === "post" ? "Confirm listing" : "List item",
      () => {
        const price = Number(amount);
        if (!Number.isInteger(price) || price < 1 || price > 4294967295) {
          feedback = "Enter a whole price in copper.";
          render();
          return;
        }
        if (review !== "post") {
          review = "post";
          render();
          return;
        }
        request("exchange", { op: "post", itemId: item.id, price });
      },
      pending,
    );
    input.addEventListener("input", () => (list.textContent = "List item"));
    bar.append(input, list);
    if (review === "post") bar.append(money(Number(amount)));
  }
  content.append(bar);
}
ui.send("screen.ready", {});

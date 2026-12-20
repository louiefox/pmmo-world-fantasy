"use strict";
const $ = (id) => document.getElementById(id);
function make(tag, text, cls) {
  const node = document.createElement(tag);
  if (text != null) node.textContent = text;
  if (cls) node.className = cls;
  return node;
}
function text(id, value) {
  const node = $(id);
  if (node.textContent !== String(value ?? "")) node.textContent = value ?? "";
}
function meter(id, value, max) {
  $(id).max = Math.max(1, max || 1);
  $(id).value = value || 0;
}
const labels = new Map();
ui.receive("anchors", (anchors) => {
  const used = new Set();
  for (const a of anchors) {
    const key = a.kind + ":" + a.id;
    used.add(key);
    let label = labels.get(key);
    if (!label) {
      label = make("div", null, "anchor " + a.kind);
      label.append(make("span"), make("progress"));
      $("anchors").append(label);
      labels.set(key, label);
    }
    label.style.left = a.x + "px";
    label.style.top = a.y + "px";
    if (/^[a-f0-9]{6}$/i.test(a.color)) label.style.color = "#" + a.color;
    if (label.firstChild.textContent !== a.text)
      label.firstChild.textContent = a.text;
    const bar = label.lastChild;
    bar.hidden = !(a.hp >= 0 && a.maxHp > 0);
    if (!bar.hidden) {
      bar.max = a.maxHp;
      bar.value = a.hp;
    }
  }
  for (const [key, label] of labels)
    if (!used.has(key)) {
      label.remove();
      labels.delete(key);
    }
});
ui.receive("viewport", (view) => {
  document.documentElement.classList.toggle("still", view.reducedMotion);
  document.documentElement.style.setProperty("--scale", view.scale);
});
ui.receive("transition", (trip) => {
  $("travel").hidden = !trip;
  if (!trip) return;
  text("destination", trip.destination);
  meter("journey", trip.progress, 1);
});

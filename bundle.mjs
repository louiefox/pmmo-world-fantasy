import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";

const read = path => JSON.parse(readFileSync(new URL(path, import.meta.url), "utf8"));
const files = readdirSync(new URL("items/", import.meta.url)).filter(f => f.endsWith(".json")).sort();
const items = Object.fromEntries(files.map(f => [f.slice(0, -5), read("items/" + f)]));
const catalog = { ...read("inventory.json"), items };
const output = new URL("../project-mmo-server/data/catalog.json", import.meta.url);
mkdirSync(new URL(".", output), { recursive: true });
writeFileSync(output, JSON.stringify(catalog, null, 2) + "\n");

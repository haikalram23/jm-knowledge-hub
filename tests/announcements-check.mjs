// Verify announcement feature wiring across Admin, Knowledge Hub, Jetro Hub, and SQL migration.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.dirname(__dirname);

const migration = fs.readFileSync(path.join(ROOT, "migration", "27_announcements.sql"), "utf8");
for (const marker of [
  "create table if not exists public.announcements",
  "public.is_hub_admin()",
  "public.can_access_hub()",
  "supabase_realtime",
]) {
  assert.ok(migration.includes(marker), `migration/27_announcements.sql must contain ${marker}`);
}

const adminHtml = fs.readFileSync(path.join(ROOT, "admin.html"), "utf8");
assert.ok(adminHtml.includes('data-tab="announcements"'), "admin.html must contain announcements tab");
assert.ok(adminHtml.includes('id="tab-announcements"'), "admin.html must contain tab-announcements panel");

const adminJs = fs.readFileSync(path.join(ROOT, "admin.js"), "utf8");
for (const marker of [
  "renderAnnouncements",
  "saveAnnouncement",
  "deleteAnnouncement",
  "/rest/v1/announcements",
]) {
  assert.ok(adminJs.includes(marker), `admin.js must contain ${marker}`);
}

const template = fs.readFileSync(path.join(ROOT, "template.html"), "utf8");
assert.ok(template.includes('data-nav="announcements"'), "template.html must contain announcements nav");

const appJs = fs.readFileSync(path.join(ROOT, "app.js"), "utf8");
for (const marker of [
  "activeAnnouncements",
  "viewAnnouncements",
  "loadAnnouncements",
  "/rest/v1/announcements",
]) {
  assert.ok(appJs.includes(marker), `app.js must contain ${marker}`);
}

const jh = fs.readFileSync(path.join(ROOT, "jh.html"), "utf8");
for (const marker of [
  'id="jhAnnBell"',
  'id="jhAnnBoard"',
  'id="jhAnnDialog"',
  "loadJhAnnouncements",
  "/rest/v1/announcements",
]) {
  assert.ok(jh.includes(marker), `jh.html must contain ${marker}`);
}

console.log("Announcements check OK: migration, Admin UI, Knowledge Hub, and Jetro Hub wiring verified.");


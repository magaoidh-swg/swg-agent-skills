#!/usr/bin/env node
// SPDX-License-Identifier: MIT
// Screenshot one page of a web application with an installed browser, headless, through
// playwright-core (no browser download). Default channel "msedge" (Microsoft Edge is on every
// Windows 10 and 11 machine); "chrome" if Chrome is installed.
//
// Usage:
//   node web-shot.mjs <url-or-path> <out.png> [--base URL] [--channel msedge|chrome]
//                     [--full] [--wait-for SELECTOR] [--click SELECTOR]
//                     [--width 1440] [--height 900] [--wait-ms 1500]
//
// <url-or-path>: a full URL, or a path such as /characters joined to --base (or $WEB_SHOT_BASE).
// Keep the address in the environment, not in a public repository: it is often a private one.
//
// Prints the page title, the final URL, the HTTP status, and any console errors.
// Exit codes: 0 saved, 1 bad arguments, 2 page failed (status >= 400 or navigation error).
import { chromium } from "playwright-core";

const args = process.argv.slice(2);
const opt = { full: false, width: 1440, height: 900, waitMs: 1500, waitFor: "", click: "", channel: "msedge", base: process.env.WEB_SHOT_BASE || "" };
const pos = [];
for (let i = 0; i < args.length; i++) {
  const a = args[i];
  if (a === "--full") opt.full = true;
  else if (a === "--base") opt.base = args[++i];
  else if (a === "--channel") opt.channel = args[++i];
  else if (a === "--wait-for") opt.waitFor = args[++i];
  else if (a === "--click") opt.click = args[++i];
  else if (a === "--width") opt.width = Number(args[++i]);
  else if (a === "--height") opt.height = Number(args[++i]);
  else if (a === "--wait-ms") opt.waitMs = Number(args[++i]);
  else pos.push(a);
}
if (pos.length !== 2) {
  console.error("usage: node web-shot.mjs <url-or-path> <out.png> [--base URL] [--channel msedge|chrome] [--full] [--wait-for SEL] [--click SEL] [--width N] [--height N] [--wait-ms N]");
  process.exit(1);
}
let [target, out] = pos;
if (!/^https?:\/\//.test(target)) {
  if (!opt.base) { console.error("A path needs --base or WEB_SHOT_BASE."); process.exit(1); }
  target = new URL(target, opt.base.endsWith("/") ? opt.base : opt.base + "/").toString();
}

const browser = await chromium.launch({ channel: opt.channel, headless: true });
const errors = [];
try {
  const page = await browser.newPage({ viewport: { width: opt.width, height: opt.height } });
  page.on("console", (m) => { if (m.type() === "error") errors.push(m.text()); });
  page.on("pageerror", (e) => errors.push(String(e)));
  const res = await page.goto(target, { waitUntil: "networkidle", timeout: 30000 });
  if (opt.waitFor) await page.waitForSelector(opt.waitFor, { timeout: 15000 });
  if (opt.click) { await page.click(opt.click); await page.waitForLoadState("networkidle"); }
  await page.waitForTimeout(opt.waitMs);
  await page.screenshot({ path: out, fullPage: opt.full });
  const status = res ? res.status() : 0;
  console.log(`saved ${out}`);
  console.log(`title: ${await page.title()}`);
  console.log(`url: ${page.url()}  status: ${status}`);
  if (errors.length) console.log(`console errors (${errors.length}):\n  ` + errors.slice(0, 10).join("\n  "));
  else console.log("console errors: none");
  if (status >= 400) process.exitCode = 2;
} catch (e) {
  console.error(`page failed: ${e.message}`);
  process.exitCode = 2;
} finally {
  await browser.close();
}

// Headless Penpot tab + MCP plugin connect, with no human click (2026-11-20; the user is away from the PC).
// Opens the RuneCraft Penpot file in Playwright's Chromium with the user's existing local Penpot session cookie,
// runs File → MCP Server → Connect, then stays alive (the MCP server only works through an open tab; the open
// websocket also keeps ~/Apps/penpot/scripts/penpot-idle-stop.sh from stopping the stack).
//   PENPOT_AUTH=<auth-token cookie> node tools/ui/penpot_headless_connect.js [--shots DIR]
// Started by tools/ui/penpot_headless_connect.sh (reads the cookie from the Zen profile; never prints it).
const path = require('path');
const { chromium } = require(process.env.PW_CORE || '/home/asreonn/Apps/nyra/node_modules/playwright-core');
const FILE = process.env.PENPOT_FILE || 'fe88f984-d025-81c5-8008-debf2d9453f5';
const TEAM = process.env.PENPOT_TEAM || '1c665877-b467-8067-8008-ac8ce0cfe183';
const shots = process.argv.includes('--shots') ? process.argv[process.argv.indexOf('--shots') + 1] : null;
const exe = path.join(process.env.HOME, '.cache/ms-playwright/chromium-1234/chrome-linux64/chrome');

(async () => {
  const browser = await chromium.launch({ executablePath: exe, headless: true, args: ['--disable-background-timer-throttling', '--disable-renderer-backgrounding'] });
  const ctx = await browser.newContext({ viewport: { width: 1600, height: 1000 } });
  await ctx.addCookies([{ name: 'auth-token', value: process.env.PENPOT_AUTH, domain: 'localhost', path: '/', httpOnly: true }]);
  const page = await ctx.newPage();
  page.on('console', m => { const t = m.text(); if (/mcp|plugin|connect/i.test(t)) console.log('CONSOLE', t.slice(0, 200)); });
  await page.goto(`http://localhost:9001/#/workspace?team-id=${TEAM}&file-id=${FILE}`, { waitUntil: 'domcontentloaded' });
  await page.waitForTimeout(20000);
  if (shots) await page.screenshot({ path: path.join(shots, '1_loaded.png') });
  const step = async (label, fn) => { try { await fn(); console.log('STEP ok', label); } catch (e) { console.log('STEP fail', label, String(e).slice(0, 160)); } };
  await step('main menu', async () => { await page.locator('[data-testid="main-menu"], button[aria-label="Main menu"], #left-header-menu-btn, .main-menu').first().click({ timeout: 8000 }); });
  await page.waitForTimeout(800);
  if (shots) await page.screenshot({ path: path.join(shots, '2_menu.png') });
  await step('file', async () => { await page.getByText(/^File$|^Dosya$/).first().hover({ timeout: 5000 }); });
  await page.waitForTimeout(800);
  await step('mcp', async () => { await page.getByText(/MCP/).first().hover({ timeout: 5000 }); });
  await page.waitForTimeout(800);
  if (shots) await page.screenshot({ path: path.join(shots, '3_mcp.png') });
  await step('connect', async () => { await page.getByText(/^Connect$|^Bağlan$/).first().click({ timeout: 5000 }); });
  await page.waitForTimeout(5000);
  if (shots) await page.screenshot({ path: path.join(shots, '4_after.png') });
  console.log('READY');
  setInterval(() => {}, 1 << 30);   // keep the tab open
})().catch(e => { console.log('FATAL', String(e)); process.exit(1); });

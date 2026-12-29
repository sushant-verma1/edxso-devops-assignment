import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {createRequire} from 'node:module';
import {base} from './helpers.mjs';

const {chromium} = createRequire(import.meta.url)(process.env.PLAYWRIGHT_MODULE || 'playwright');
const browser = await chromium.launch({headless:true, ...(process.env.BROWSER_EXE ? {executablePath:process.env.BROWSER_EXE} : {})});
try {
  const page = await browser.newPage();
  const destinations = new Set();
  page.on('console', message => {
    if (message.type() === 'error' && /content security policy/i.test(message.text())) {
      console.error(JSON.stringify({event:'browser_content_security_policy_violation'}));
    }
  });
  page.on('requestfailed', request => {
    if (new URL(request.url()).pathname === '/api/generate') {
      console.error(JSON.stringify({event:'generation_request_failed'}));
    }
  });
  page.on('request', request => destinations.add(new URL(request.url()).origin));
  await page.goto(base);
  await page.getByLabel('Email').fill(`origin-${crypto.randomBytes(6).toString('hex')}@example.invalid`);
  await page.getByLabel('Password (12+ characters)').fill(`fixture-${crypto.randomBytes(18).toString('hex')}`);
  await page.getByRole('button', {name:'Register'}).click();
  await page.getByRole('heading', {name:'Generate'}).waitFor();
  await page.getByLabel('Prompt').fill('Fictional release origin check');
  const submitted = page.waitForRequest(request => request.method() === 'POST' && new URL(request.url()).pathname === '/api/generate');
  await page.getByRole('button', {name:'Generate (10 credits)'}).click();
  const request = await submitted;
  assert.equal(new URL(request.url()).origin, base, 'generation request left the release origin');
  const response = await request.response();
  assert.ok(response, 'generation request did not receive a response');
  assert.equal(response.status(), 202);
  const body = await response.json();
  assert.match(body.id, /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i, 'generation response lacks a job ID');
  assert.deepEqual([...destinations], [base], 'frontend contacted another origin');
  console.log(JSON.stringify({scenario:'release_bundle_generation_same_origin',result:'PASS'}));
} finally { await browser.close(); }

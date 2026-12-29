const base = 'http://127.0.0.1:18446';
const keepAlive = setTimeout(() => {}, 6000);
try {
  const htmlResponse = await fetch(base, {signal: AbortSignal.timeout(5000)});
  if (!htmlResponse.ok) throw new Error('frontend_status');
  const html = await htmlResponse.text();
  const match = html.match(/src="([^\"]+\.js)"/);
  if (!match) throw new Error('bundle_missing');
  const bundleUrl = new URL(match[1], base);
  if (bundleUrl.origin !== base) throw new Error('bundle_origin');
  const bundleResponse = await fetch(bundleUrl, {signal: AbortSignal.timeout(5000)});
  if (!bundleResponse.ok) throw new Error('bundle_status');
  if (!(await bundleResponse.text()).includes('http://localhost:8000/api')) throw new Error('incorrect_url_absent');
  console.log('SERVED_BAD_GENERATION_URL_PRESENT=true');
} catch (error) {
  console.error(JSON.stringify({event:'bundle_verification_failed',reason:error.message}));
  process.exitCode = 1;
} finally { clearTimeout(keepAlive); }

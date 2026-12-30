const base = 'http://127.0.0.1:18446';
// The edge has just restarted. Bound the two requests independently and
// report which one failed. The drill measures from before the deployment.
let step = 'html';
async function readAsset(url) {
  for (let attempt = 1; ; attempt++) {
    try {
      const response = await fetch(url, {signal: AbortSignal.timeout(15000)});
      if (!response.ok) throw new Error(`${step}_status`);
      return await response.text();
    } catch (error) {
      if (attempt !== 1 || error.name !== 'TimeoutError') throw error;
      console.error(JSON.stringify({event:'bundle_fetch_timeout_retry',step}));
    }
  }
}
try {
  const html = await readAsset(base);
  const match = html.match(/src="([^\"]+\.js)"/);
  if (!match) throw new Error('bundle_missing');
  const bundleUrl = new URL(match[1], base);
  if (bundleUrl.origin !== base) throw new Error('bundle_origin');
  step = 'bundle';
  if (!(await readAsset(bundleUrl)).includes('http://localhost:8000/api')) throw new Error('incorrect_url_absent');
  console.log('SERVED_BAD_GENERATION_URL_PRESENT=true');
} catch (error) {
  console.error(JSON.stringify({event:'bundle_verification_failed',step,reason:error.message,code:error.cause?.code}));
  process.exitCode = 1;
}

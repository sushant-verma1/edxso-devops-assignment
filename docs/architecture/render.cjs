// Render the two version-controlled Mermaid blocks with local Mermaid and Playwright.
// PLAYWRIGHT_MODULE must point to an installed Playwright module; BROWSER_EXE to Chromium.
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.BROWSER_EXE });
  try {
    const page = await browser.newPage({ viewport: { width: 1800, height: 1200 }, deviceScaleFactor: 2 });
    for (const name of ['system', 'security']) {
      const text = fs.readFileSync(path.join(__dirname, `${name}.md`), 'utf8');
      const match = text.match(/```mermaid\s*\n([\s\S]*?)```/);
      if (!match) throw new Error(`Missing Mermaid block: ${name}`);
      await page.setContent('<!doctype html><style>body{margin:20px;background:#fff}#diagram{width:1600px}#diagram svg{width:100%;height:auto;max-width:none !important}</style><div id="diagram"></div>');
      await page.addScriptTag({ path: require.resolve('mermaid/dist/mermaid.min.js') });
      const svg = await page.evaluate(async (source) => {
        mermaid.initialize({ startOnLoad: false, securityLevel: 'strict', theme: 'default' });
        return (await mermaid.render('diagram-svg', source)).svg;
      }, match[1]);
      await page.locator('#diagram').evaluate((element, content) => { element.innerHTML = content; }, svg);
      fs.writeFileSync(path.join(__dirname, `${name}.svg`), svg);
      await page.locator('#diagram').screenshot({ path: path.join(__dirname, `${name}.png`) });
      console.log(`${name}: SVG and PNG rendered`);
    }
  } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });

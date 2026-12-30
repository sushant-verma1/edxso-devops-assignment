import { readdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import assert from 'node:assert/strict';

const app = createRequire(new URL('./react-app/package.json', import.meta.url));
const scripts = createRequire(app.resolve('react-scripts/package.json'));
const plugin = createRequire(scripts.resolve('html-webpack-plugin'));
assert.throws(() => plugin.resolve('html-minifier-terser'), { code: 'MODULE_NOT_FOUND' });
for (const dir of ['./node_modules/.pnpm/', './react-app/node_modules/.pnpm/']) {
  const entries = readdirSync(new URL(dir, import.meta.url));
  assert(!entries.some(name => name.startsWith('html-minifier-terser@')), dir);
}
console.log('HTML_MINIFIER_TERSER_ABSENT=PASS');

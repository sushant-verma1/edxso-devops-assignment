import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {retireAgeException} from '../../infra/prometheus/ui-patch/retire-age-exception.mjs';
const source=readFileSync(new URL('../../infra/prometheus/ui-patch/react-app/pnpm-workspace.yaml',import.meta.url),'utf8');
assert.equal(retireAgeException(source,Date.parse('2026-12-30T18:29:25.211Z')),source);
const retired=retireAgeException(source,Date.parse('2026-12-30T18:29:25.212Z'));
assert(!retired.includes('node-forge@1.5.0'));
assert(retired.includes('minimumReleaseAge: 4320'));
const lf=source.replace(/\r\n/g,'\n');
assert(!retireAgeException(lf,Date.parse('2026-12-30T18:29:25.212Z')).includes('node-forge@1.5.0'));
assert.throws(()=>retireAgeException('unexpected config',Date.parse('2026-12-31T00:00:00Z')));
const broadened=source.replace('  - node-forge@1.5.0','  - node-forge@1.5.0\n  - other-package@1.0.0');
const duplicate=source+'\nminimumReleaseAgeExclude:\n  - other-package@1.0.0\n';
for(const now of [Date.parse('2026-12-29T00:00:00Z'),Date.parse('2026-12-31T00:00:00Z')]){
  assert.throws(()=>retireAgeException(broadened,now));
  assert.throws(()=>retireAgeException(duplicate,now));
}
console.log(JSON.stringify({scenario:'prometheus_age_exception_expiry',result:'PASS'}));

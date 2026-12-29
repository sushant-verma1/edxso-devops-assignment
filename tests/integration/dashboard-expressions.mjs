import assert from 'node:assert/strict';import {readFileSync} from 'node:fs';
const source=readFileSync('infra/dashboard/dashboard.js','utf8');
for(const expression of ['sum(jobs_terminal{state="failed"}) / (sum(jobs_terminal) > 0)','synthetic_last_run_success and synthetic_runs_total > 0']) assert.ok(source.includes(expression),'dashboard must use the boundary-tested expression');
console.log(JSON.stringify({scenario:'dashboard_boundary_expressions_match_fixture',result:'PASS'}));

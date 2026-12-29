import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';

const deadline=Date.parse('2026-12-30T18:29:25.212Z');
const block=/\r?\n# Time-limited exception: upstream 1\.5\.0 fixes GHSA hostname validation\.\r?\nminimumReleaseAgeExclude:\r?\n  - node-forge@1\.5\.0\r?\n\s*$/;
export function retireAgeException(source,now){
  const keys=source.match(/^\s*minimumReleaseAgeExclude\s*:/gm)||[];
  if(keys.length!==1||!block.test(source))throw new Error('Unexpected package-age exception configuration');
  if(now<deadline)return source;
  return source.replace(block,'\n');
}
if(process.argv[1]===fileURLToPath(import.meta.url)){
  const file=new URL('./react-app/pnpm-workspace.yaml',import.meta.url);
  const source=readFileSync(file,'utf8'),updated=retireAgeException(source,Date.now());
  if(updated!==source)writeFileSync(file,updated);
  console.log(updated===source?'NODE_FORGE_AGE_EXCEPTION_ACTIVE':'NODE_FORGE_AGE_EXCEPTION_RETIRED');
}

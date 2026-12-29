import hashlib,json,subprocess,sys

def measured(ref):
 text=subprocess.check_output(['git','show',f'{ref}:tests/load/burst.js']).decode('utf-8-sig').replace('\r\n','\n')
 return text.split('export default function',1)[1].split('export function handleSummary',1)[0].strip()
a,b=map(measured,sys.argv[1:3]);assert a==b,'Measured iteration differs'
print(json.dumps({'baseline_ref':sys.argv[1],'tuned_ref':sys.argv[2],'measured_iteration_sha256':hashlib.sha256(a.encode()).hexdigest(),'equal':True}))

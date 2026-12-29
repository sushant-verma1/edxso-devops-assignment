$ErrorActionPreference='Stop'
$argsCompose=@('--env-file','.env','--env-file','.env.monitoring','-f','compose.yaml','-f','compose.monitoring.yaml')
function Query-Alert {
 $js='const q=encodeURIComponent(`ALERTS{alertname="RepeatedAccessDenials",alertstate="firing"}`);fetch(`http://prometheus:9090/api/v1/query?query=${q}`).then(async r=>{if(!r.ok)throw Error(`query`);const d=await r.json();console.log(d.data.result.length)}).catch(()=>process.exit(1))'
 $value=docker compose @argsCompose exec -T synthetic node -e $js
 if($LASTEXITCODE -ne 0){throw 'Prometheus query failed'}
 return [int]$value
}
function Receiver([string]$status,[DateTimeOffset]$since){
 return @(docker compose @argsCompose logs --no-color --no-log-prefix alert-receiver 2>$null | ForEach-Object {try{$_|ConvertFrom-Json}catch{}} | Where-Object {$_.name -eq 'RepeatedAccessDenials' -and $_.status -eq $status -and [DateTimeOffset]$_.time -ge $since})
}
if((Query-Alert) -ne 0){throw 'Denial alert already firing'}
$start=[DateTimeOffset]::UtcNow
Write-Output "TIMESTAMP: $($start.ToString('o')); scenario=controlled_six_unauthenticated_requests"
$js="(async()=>{const statuses=[];for(let i=0;i<6;i++){const r=await fetch('http://127.0.0.1:18431/api/jobs/00000000-0000-4000-8000-000000000000');statuses.push(r.status)}console.log('HTTP_STATUSES='+statuses.join(','));if(statuses.some(x=>x!==401))process.exitCode=1})().catch(()=>process.exitCode=1)"
node -e $js
if($LASTEXITCODE -ne 0){throw 'Unexpected authorization response'}
$deadline=[DateTimeOffset]::UtcNow.AddSeconds(120)
do{$events=Receiver 'firing' $start;if($events.Count -gt 0){break};Start-Sleep -Seconds 5}while([DateTimeOffset]::UtcNow -lt $deadline)
if(!$events){throw 'Security alert was not delivered'}
Write-Output ('DELIVERED_FIRING: '+($events[0] | ConvertTo-Json -Compress))
$deadline=[DateTimeOffset]::UtcNow.AddSeconds(240)
do{$events=Receiver 'resolved' $start;if($events.Count -gt 0){break};Start-Sleep -Seconds 10}while([DateTimeOffset]::UtcNow -lt $deadline)
if(!$events){throw 'Security alert did not resolve'}
Write-Output ('DELIVERED_RESOLVED: '+($events[0] | ConvertTo-Json -Compress))
Write-Output 'REBUILT MONITORING SECURITY ALERT PASS'

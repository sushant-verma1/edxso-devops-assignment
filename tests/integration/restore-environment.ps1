$ErrorActionPreference='Stop'
$names=@('EDXSO_TEST_PROJECT','APP_PORT','PUBLIC_ORIGIN','TEST_ORIGIN','SIMULATION_SECONDS','WORKER_CONCURRENCY')
$original=@{};foreach($name in $names){$original[$name]=[Environment]::GetEnvironmentVariable($name,'Process')}
try {
 foreach($name in $names){[Environment]::SetEnvironmentVariable($name,"fixture-$name",'Process')}
 function git {'fixture-revision'}
 function docker {
  if($args -contains 'up'){$global:LASTEXITCODE=42}
  elseif($args -contains 'down'){$global:LASTEXITCODE=if($global:fakeDownFailure){43}else{0}}
  else{throw 'Unexpected Docker command'}
 }
 foreach($global:fakeDownFailure in @($false,$true)){
  $caught=$false
  try{& ./docs/evidence/g5/app-restore-v4-caller.ps1 *> $null}
  catch{$caught=$true;$expected=if($global:fakeDownFailure){'disposable fixture cleanup failed'}else{'startup failed'};if($_.Exception.Message -ne $expected){throw}}
  if(-not $caught){throw 'Expected injected failure'}
  foreach($name in $names){if([Environment]::GetEnvironmentVariable($name,'Process') -cne "fixture-$name"){throw "Environment not restored: $name"}}
  "ENVIRONMENT_RESTORED_AFTER_$(if($global:fakeDownFailure){'CLEANUP'}else{'STARTUP'})_FAILURE=PASS"
 }
}finally{
 foreach($name in $names){[Environment]::SetEnvironmentVariable($name,$original[$name],'Process')}
 Remove-Item Function:docker,Function:git -ErrorAction SilentlyContinue
 Remove-Variable fakeDownFailure -Scope Global -ErrorAction SilentlyContinue
}

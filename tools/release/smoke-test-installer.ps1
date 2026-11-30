# Installs Setup silently into a temp folder, checks the files, starts the app
# twice and requires it to open its encrypted database both times (first launch
# makes the key and the database; the second proves both survive a restart),
# checks that of two copies started together only one stays,
# then uninstalls it. Run on Windows after build-installer.ps1.
# Used by CI and by the release workflow. It refuses to run where the app already
# has data, so it can never touch a shop's database.
param(
  [string]$Root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
)
$ErrorActionPreference = 'Stop'

$dataDir = Join-Path $env:APPDATA 'Apparel PoS\Apparel PoS'
$database = Join-Path $dataDir 'apparel_pos.db'
$report = Join-Path $dataDir 'startup-status.txt'
if (Test-Path $database) { throw "$database already exists: this test only runs on a machine with no Apparel PoS data" }

$setup = (Get-ChildItem (Join-Path $Root 'build/installer/ApparelPoS-Setup-*.exe') | Select-Object -First 1).FullName
$temp = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { $env:TEMP }
$dir = Join-Path $temp 'ApparelPoS-test'
$log = Join-Path $temp 'setup.log'
$p = Start-Process $setup -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/DIR=`"$dir`"", "/LOG=`"$log`"" -Wait -PassThru
if ($p.ExitCode -ne 0) { Get-Content $log -Tail 40; throw "Setup exited with $($p.ExitCode)" }

Get-ChildItem $dir | Select-Object Name, Length | Format-Table | Out-String | Write-Host
# the SQLite library comes from the sqlite3 build hook (SQLCipher); require one
if (-not (Get-ChildItem $dir -Filter *.dll | Where-Object { $_.Name -match 'sqlite3|sqlcipher' })) {
  throw 'no SQLite/SQLCipher library was installed'
}
foreach ($f in 'pos_windows.exe', 'flutter_windows.dll', 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll', 'unins000.exe') {
  if (-not (Test-Path (Join-Path $dir $f))) { throw "$f is missing after install" }
}
if (-not (Test-Path (Join-Path $dir 'data\flutter_assets'))) { throw 'the app data folder is missing after install' }

function Show-DataFolder {
  if (Test-Path $dataDir) {
    Get-ChildItem $dataDir -Recurse | Select-Object Name, Length, LastWriteTime | Format-Table | Out-String | Write-Host
  } else { Write-Host "$dataDir does not exist" }
}

foreach ($launch in 'first', 'second') {
  if (Test-Path $report) { Remove-Item $report -Force }
  $app = Start-Process (Join-Path $dir 'pos_windows.exe') -PassThru
  if ($launch -eq 'first') {
    # A second copy started at once (a double click): exactly one must stay.
    # Either may be the one that stays: whichever takes the lock first.
    $other = Start-Process (Join-Path $dir 'pos_windows.exe') -PassThru
    foreach ($i in 1..20) {
      if ($app.HasExited -or $other.HasExited) { break }
      Start-Sleep -Seconds 1
    }
    Start-Sleep -Seconds 3
    $running = @($app, $other | Where-Object { -not $_.HasExited })
    Write-Host "two copies started: first running=$(-not $app.HasExited), second running=$(-not $other.HasExited)"
    if ($running.Count -ne 1) {
      $running | Stop-Process -Force
      throw "expected exactly one copy to stay running, found $($running.Count)"
    }
    $closed = if ($app.HasExited) { $app } else { $other }
    if ($closed.ExitCode -ne 0) { throw "the extra copy ended with exit code $($closed.ExitCode)" }
    $app = $running[0]
  }
  $status = $null
  foreach ($i in 1..60) {
    Start-Sleep -Seconds 1
    if (Test-Path $report) { $status = Get-Content $report -Raw }
    if ($status -or $app.HasExited) { break }
  }
  Start-Sleep -Seconds 5
  $stopped = $app.HasExited
  if (-not $stopped) { Stop-Process -Id $app.Id -Force; $app.WaitForExit() }
  Show-DataFolder
  if ($stopped) { throw "$launch launch: the installed app stopped (exit code $($app.ExitCode)); report: $status" }
  if (-not $status) { throw "$launch launch: no start-up report after 60 seconds" }
  if ($status.Trim() -ne 'ok') { throw "$launch launch: the app did not start. $status" }
  if (-not (Test-Path $database)) { throw "$launch launch: there is no database file" }
  $stream = [System.IO.File]::Open($database, 'Open', 'Read', 'ReadWrite')
  try { $head = New-Object byte[] 15; [void]$stream.Read($head, 0, 15) } finally { $stream.Close() }
  if ([System.Text.Encoding]::ASCII.GetString($head) -eq 'SQLite format 3') { throw "$launch launch: the database is not encrypted" }
  Write-Host "$launch launch: the app opened its encrypted database."
}

Start-Process (Join-Path $dir 'unins000.exe') -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait | Out-Null
Start-Sleep -Seconds 3
if (Test-Path (Join-Path $dir 'pos_windows.exe')) { throw 'the app is still there after uninstall' }
Write-Host 'Installer smoke test passed.'

#requires -Version 7.2
param([switch]$Native)
$ErrorActionPreference='Stop'
$s="$PSScriptRoot/../scripts"
$t=[IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()))).FullName
$dir=[IO.Directory]::CreateDirectory((Join-Path $t '样本 files')).FullName
$opts=if ($Native) {@{}} else {@{ToolsRoot="$t/absent"}}
try {
    foreach ($name in 'a','b','c') {
        [IO.File]::WriteAllText("$dir/$name.txt",('x'*4096)+[string]($name -eq 'c'))
    }
    $group=@(& "$s/Find-Duplicates.ps1" -Root $dir -MinBytes 1024 @opts)
    if ($group.Count -ne 1 -or $group[0].Files.Count -ne 2 -or $group[0].Bytes -ne 4101) {throw 'Duplicate grouping'}
    if ($Native -and $group[0].Source -ne 'Czkawka') {throw 'Expected Czkawka'}
    $app=Join-Path $t 'apps.json'
    '[{"DisplayName":"Demo </script>","EstimatedSizeKb":42,"UninstallString":"private-data"}]' | Set-Content -LiteralPath $app
    $config=@{Root=$dir;Top=2;OutputDirectory=$t;BcuJson=$app;DuplicateRoot=$dir;MinBytes=1024}
    $first=& "$s/Generate-Report.ps1" @opts @config
    $next=& "$s/Generate-Report.ps1" @opts @config -Before $first.Snapshot
    $doc=Get-Content -LiteralPath $next.Snapshot -Raw | ConvertFrom-Json
    if ($null -eq $doc.Volumes[0].Delta -or $doc.Rows.Count -ne 6 -or $doc.Rows[0].Id -ne 'A001') {throw 'Snapshot or item count'}
    if ($Native -and 'WizTree' -notin $doc.Rows.Source) {throw 'Expected WizTree'}
    $html=Get-Content -LiteralPath $next.Html -Raw
    if ($html -match 'private-data|Demo </script>|__DATA__') {throw 'Unexpected HTML data'}
    if ([IO.Directory]::GetFiles($dir).Count -ne 3) {throw 'Files changed'}
    "PASS Native=$Native"
} finally {
    foreach ($file in [IO.Directory]::GetFiles($dir)) {[IO.File]::Delete($file)}
    [IO.Directory]::Delete($dir)
    foreach ($file in [IO.Directory]::GetFiles($t)) {[IO.File]::Delete($file)}
    [IO.Directory]::Delete($t)
}

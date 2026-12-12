#requires -Version 7.2
param(
    [string[]]$Root=@('C:\'),[ValidateRange(1,200)][int]$Top=20,
    [string]$DuplicateRoot,[ValidateRange(1024,9223372036854775807)][long]$MinBytes=10MB,
    [switch]$IncludeApps,[string]$BcuJson,[string]$Before,
    [string]$OutputDirectory=(Join-Path $env:LOCALAPPDATA 'DiskAuditReports'),
    [string]$ToolsRoot="$env:LOCALAPPDATA\Programs\DiskAuditTools"
)
$ErrorActionPreference='Stop'
$prior=if ($Before) {Get-Content -LiteralPath $Before -Raw | ConvertFrom-Json}
if ($Before -and $prior.Schema -ne 1) {throw 'Expected a disk report snapshot'}
$scan=@(& "$PSScriptRoot/Scan-Disk.ps1" -Root $Root -Top $Top -ToolsRoot $ToolsRoot)
$volumes=@(foreach ($v in ($scan | Where-Object Kind -eq Free | Sort-Object Path -Unique)) {
    $prev=$prior.Volumes | Where-Object Path -eq $v.Path | Select-Object -First 1
    [pscustomobject]@{Path=$v.Path;Free=$v.Bytes;Delta=if ($prev) {$v.Bytes-$prev.Free}}
})
function New-Row($Category,$Label,$Location,$Bytes,$Source,$Advice) {
    [pscustomobject]@{Category=$Category;Label=$Label;Location=$Location;Bytes=$Bytes;Source=$Source;Advice=$Advice}
}
$rows=@(
    foreach ($entry in $scan) {
        if ($entry.Kind -eq 'Free') {continue}
        $type=if ($entry.Kind -eq 'File') {'大文件'} else {'一级项目'}
        New-Row $type (Split-Path $entry.Path -Leaf) $entry.Path $entry.Bytes $entry.Source '待核实 · 不直接删除'
    }
    if ($DuplicateRoot) {
        foreach ($group in (& "$PSScriptRoot/Find-Duplicates.ps1" -Root $DuplicateRoot -MinBytes $MinBytes -ToolsRoot $ToolsRoot)) {
            New-Row '重复组' "$($group.Files.Count) 份" ($group.Files -join [Environment]::NewLine) $group.Bytes $group.Source '高风险 · 核对用途及硬链接'
        }
    }
    if ($IncludeApps -or $BcuJson) {
        foreach ($app in (& "$PSScriptRoot/Get-Applications.ps1" -BcuJson $BcuJson -ToolsRoot $ToolsRoot)) {
            New-Row '应用' "$($app.Name) $($app.Version)" $app.Location $app.Bytes $app.Source '仅卸载 · 先确认依赖'
        }
    }
)
$rows=@($rows | Sort-Object @{Expression='Bytes';Descending=$true},Category,Label,Location)
for ($i=0;$i -lt $rows.Count;$i++) { $rows[$i] | Add-Member Id ('A{0:D3}' -f ($i+1)) }
$stamp=Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$record=[ordered]@{Schema=1;Created=$stamp;Previous=$prior.Created;Volumes=$volumes;Rows=$rows;Roots=$Root;DuplicateRoot=$DuplicateRoot;Apps=[bool]($IncludeApps -or $BcuJson)}
$json=ConvertTo-Json -InputObject $record -Depth 6 -Compress -EscapeHandling EscapeHtml
$template=Get-Content -LiteralPath "$PSScriptRoot/../references/report.html" -Raw
$base=Join-Path $OutputDirectory ("disk-"+(Get-Date -Format yyyyMMdd-HHmmss)+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
$null=[IO.Directory]::CreateDirectory($OutputDirectory)
[IO.File]::WriteAllText("$base.json",$json)
[IO.File]::WriteAllText("$base.html",$template.Replace('__DATA__',$json))
[pscustomobject]@{Html="$base.html"; Snapshot="$base.json"; Count=$rows.Count}

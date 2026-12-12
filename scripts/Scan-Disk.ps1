#requires -Version 7.2
param([string[]]$Root=@('C:\'),[ValidateRange(1,200)][int]$Top=20,
    [string]$ToolsRoot="$env:LOCALAPPDATA\Programs\DiskAuditTools")
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Tools.ps1"
. "$PSScriptRoot/Files.ps1"
$exe=Find-DiskTool WizTree
foreach ($path in $Root) {
    $folder=Resolve-PlainFolder $path
    $csv=Join-Path ([IO.Path]::GetTempPath()) ("wiz-"+[guid]::NewGuid()+'.csv')
    try {
        if (!$exe) {throw 'WizTree missing'}
        $volume=[IO.DriveInfo]::new($folder.Root.FullName)
        $free=$volume.AvailableFreeSpace
        Invoke-DiskTool $exe @($folder.FullName,"/export=$csv",'/admin=0','/exportfolders=1','/exportfiles=1') 900
        $skip=[int]((Get-Content -LiteralPath $csv -First 1) -notmatch 'File Name,')
        $queues=@{Entry=[Collections.Generic.PriorityQueue[string,long]]::new();File=[Collections.Generic.PriorityQueue[string,long]]::new()}
        $seen=$false
        Get-Content -LiteralPath $csv | Select-Object -Skip $skip | ConvertFrom-Csv | ForEach-Object {
            if (!$_.'File Name' -or $_.Allocated -notmatch '^\d+$') {throw 'Unexpected WizTree CSV'}
            $item=$_.'File Name'.TrimEnd('\')
            if ($item -eq $folder.FullName.TrimEnd('\')) {$seen=$true;return}
            if (!$item.StartsWith($folder.FullName.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) {return}
            if ([IO.Path]::GetDirectoryName($item).TrimEnd('\') -eq $folder.FullName.TrimEnd('\')) {
                $queues.Entry.Enqueue($item,[long]$_.Allocated)
                if ($queues.Entry.Count -gt $Top) {[void]$queues.Entry.Dequeue()}
            }
            if (!$_.'File Name'.EndsWith('\')) {
                $queues.File.Enqueue($item,[long]$_.Allocated)
                if ($queues.File.Count -gt $Top) {[void]$queues.File.Dequeue()}
            }
        }
        if (!$seen) {throw 'Missing root in WizTree export'}
        [pscustomobject]@{Kind='Free';Path=$volume.Name;Bytes=$free;Source='WizTree'}
        foreach ($kind in 'Entry','File') {
            $queues[$kind].UnorderedItems | Sort-Object Item2 -Descending | ForEach-Object {
                [pscustomobject]@{Kind=$kind;Path=$_.Item1;Bytes=$_.Item2;Source='WizTree'}
            }
        }
    } catch {
        Write-Warning "$_ ; using logical sizes via PowerShell"
        & "$PSScriptRoot/Analyze-CDrive.ps1" -Root $path -Top $Top | Select-Object *,@{n='Source';e={'PowerShell'}}
    } finally {[IO.File]::Delete($csv)}
}

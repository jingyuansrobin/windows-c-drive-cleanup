#requires -Version 7.2
param([Parameter(Mandatory)][string]$Root,[ValidateRange(1024,9223372036854775807)][long]$MinBytes=10MB,
    [string]$ToolsRoot="$env:LOCALAPPDATA\Programs\DiskAuditTools")
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Tools.ps1"
. "$PSScriptRoot/Files.ps1"
$folder=Resolve-PlainFolder $Root
$exe=Find-DiskTool Czkawka
function New-DuplicateGroup($Files,$Bytes,$Source) {
    if ($Files.Count -ge 2) {
        [pscustomobject]@{Files=@($Files|Sort-Object);Bytes=([long]$Bytes*($Files.Count-1));Source=$Source}
    }
}
$tmp=Join-Path ([IO.Path]::GetTempPath()) ("dup-"+[guid]::NewGuid()+'.json')
try {
    if (!$exe) {throw 'Czkawka missing'}
    Invoke-DiskTool $exe @('dup','-d',$folder.FullName,'-m',"$MinBytes",'-s','HASH','-D','NONE','-C',$tmp,'-W','-H','-N') 1800
    $groups=Get-Content -LiteralPath $tmp -Raw | ConvertFrom-Json -AsHashtable
    if ($groups -isnot [Collections.IDictionary]) {throw 'Unexpected Czkawka data'}
    foreach ($size in $groups.Keys) {
        foreach ($g in $groups[$size]) {New-DuplicateGroup $g.path $size Czkawka}
    }
} catch {
    Write-Warning "$_ ; using SHA-256 via PowerShell"
    Get-PlainFile $folder | Where-Object Length -ge $MinBytes | Group-Object Length |
        Where-Object Count -gt 1 | ForEach-Object {
            $size=$_.Name
            $_.Group | Get-FileHash -Algorithm SHA256 | Group-Object Hash | Where-Object Count -gt 1 |
                ForEach-Object { New-DuplicateGroup $_.Group.Path $size PowerShell }
        }
} finally {[IO.File]::Delete($tmp)}

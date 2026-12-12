param([string]$ToolsRoot="$env:LOCALAPPDATA\Programs\DiskAuditTools")
. "$PSScriptRoot/Tools.ps1"
foreach ($name in $Catalog.Keys) {
    $exe=Find-DiskTool $name
    $version=if ($exe) {
        if ($name -eq 'Czkawka') {(& $exe --version | Select-Object -First 1) -replace '^czkawka ',''}
        else {(Get-Item -LiteralPath $exe).VersionInfo.FileVersion}
    }
    [pscustomobject]@{Name=$name; Found=[bool]$exe; Version=$version; Tested=$Catalog[$name].Version; Path=$exe}
}

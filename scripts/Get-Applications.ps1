#requires -Version 7.2
param([string]$BcuJson,[string]$ToolsRoot="$env:LOCALAPPDATA\Programs\DiskAuditTools")
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Tools.ps1"
$temp=Join-Path ([IO.Path]::GetTempPath()) ("bcu-"+[guid]::NewGuid()+'.json')
try {
    $source='BCU import'
    if (!$BcuJson) {
        $exe=Find-DiskTool BCU
        if (!$exe) {throw 'BCU missing'}
        if (![Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrator')) {
            throw 'BCU export requires elevation. No elevation requested'
        }
        Invoke-DiskTool $exe @('export',$temp,'/U','/F=json')
        $BcuJson=$temp
        $source='BCU'
    }
    $apps=Get-Content -LiteralPath $BcuJson -Raw | ConvertFrom-Json
    if (!$apps.DisplayName) {throw 'Unexpected BCU data'}
    foreach ($app in $apps) {
        if ($app.DisplayName) {
            [pscustomobject]@{Name=$app.DisplayName;Version=$app.DisplayVersion;Location=$app.InstallLocation
                Source=$source;Bytes=if ($app.EstimatedSizeKb -gt 0) {[long]$app.EstimatedSizeKb*1KB}}
        }
    }
} catch {
    if ($BcuJson -and $BcuJson -ne $temp) {throw}
    Write-Warning "$_ ; using registry and Appx"
    & "$PSScriptRoot/Get-Apps.ps1" | Select-Object *,@{n='Bytes';e={$null}}
} finally {[IO.File]::Delete($temp)}

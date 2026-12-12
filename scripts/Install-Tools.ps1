#requires -Version 7.2
[CmdletBinding(SupportsShouldProcess)]
param([ValidateSet('WizTree','Czkawka','BCU')][string[]]$Name=@('WizTree','Czkawka','BCU'),
      [string]$ToolsRoot="$env:LOCALAPPDATA\Programs\DiskAuditTools",[switch]$Apply)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Tools.ps1"
foreach ($tool in $Name) {
    $spec=$Catalog[$tool]
    if (Find-DiskTool $tool) { Write-Output "$tool already present"; continue }
    $dest=Join-Path $ToolsRoot ($spec.Path.Split('\')[0])
    if (Test-Path -LiteralPath $dest) {throw "Existing path, inspect manually: $dest"}
    if (!$Apply) {Write-Output "$($spec.Url) -> $dest"; continue}
    if (!$PSCmdlet.ShouldProcess($dest,"Download and verify $tool")) {continue}
    $stage=[IO.Directory]::CreateDirectory((Join-Path $ToolsRoot ([guid]::NewGuid().ToString()))).FullName
    $package=Join-Path $stage ([IO.Path]::GetFileName($spec.Url))
    try {
        Invoke-WebRequest -Uri $spec.Url -OutFile $package -TimeoutSec 180
        if ((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ne $spec.Hash) {throw "Checksum mismatch: $tool"}
        if ($tool -eq 'Czkawka') { [IO.File]::Move($package,$dest) }
        else {
            $dir=[IO.Directory]::CreateDirectory((Join-Path $stage 'unpack')).FullName
            if ($tool -eq 'WizTree') {Expand-Archive -LiteralPath $package -DestinationPath $dir}
            else {
                & "$env:WINDIR\System32\tar.exe" -xf $package -C $dir
                if ($LASTEXITCODE) {throw 'A Windows tar with 7z support is required'}
            }
            $file=Get-ChildItem -LiteralPath $dir -Recurse -File | Where-Object Name -eq (Split-Path $spec.Path -Leaf) | Select-Object -First 1
            if (!$file) {throw "Unexpected archive: $tool"}
            $source=if ($tool -eq 'BCU') {$file.Directory.Parent.FullName} else {$file.Directory.FullName}
            if (!(Test-Path -LiteralPath (Join-Path $source ($spec.Path -split '\\',2)[1]))) {throw 'Unexpected layout'}
            [IO.Directory]::Move($source,$dest)
            if ($dir -ne $source -and ![IO.Directory]::GetFileSystemEntries($dir).Length) {[IO.Directory]::Delete($dir)}
        }
        Write-Output "Installed: $dest"
    } finally {
        [IO.File]::Delete($package)
        if (![IO.Directory]::GetFileSystemEntries($stage).Length) {[IO.Directory]::Delete($stage)}
        else {Write-Warning "Inspect staging files: $stage"}
    }
}

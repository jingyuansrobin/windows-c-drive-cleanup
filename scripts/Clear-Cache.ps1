#requires -Version 7.2
[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param(
    [Parameter(Mandatory)][ValidateSet('EdgeDefault','ChromeDefault','DirectX')][string]$Target,
    [ValidateRange(1,3650)][int]$Days = 7,
    [switch]$Apply
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Files.ps1"
$paths = @{
    EdgeDefault='Microsoft\Edge\User Data\Default\Cache\Cache_Data'
    ChromeDefault='Google\Chrome\User Data\Default\Cache\Cache_Data'
    DirectX='D3DSCache'
}
$local = [Environment]::GetFolderPath('LocalApplicationData')
if (!$local) { throw 'Local application data unavailable' }
$path = [IO.Path]::Combine($local,$paths[$Target])
if (!(Test-Path -LiteralPath $path)) { Write-Warning "Missing: $path"; return }
$folder = Resolve-PlainFolder $path
$cutoff = [datetime]::UtcNow.AddDays(-$Days)
# Deliberately non-recursive. Leave directories, links and recent files alone.
$files = @($folder.GetFiles() | Where-Object {
    !($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -and $_.LastWriteTimeUtc -lt $cutoff
})
$removed = 0
$failed = 0
if ($Apply -and $files.Count -and $PSCmdlet.ShouldProcess($folder.FullName,"Permanently remove $($files.Count) cache files older than $Days days")) {
    foreach ($file in $files) {
        try {
            $null = Resolve-PlainFolder $path
            $file.Refresh()
            if (!$file.Exists -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.LastWriteTimeUtc -ge $cutoff) {
                $failed++
                continue
            }
            Remove-Item -LiteralPath $file.FullName -ErrorAction Stop
            $removed++
        } catch { $failed++; Write-Warning $_.Exception.Message }
    }
}
[pscustomobject]@{
    Path=$folder.FullName; Candidates=$files.Count; CandidateBytes=[long](($files|Measure-Object Length -Sum).Sum)
    Removed=$removed; SkippedDuringApply=$failed
}

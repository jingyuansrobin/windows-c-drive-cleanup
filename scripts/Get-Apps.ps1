#requires -Version 7.2
$keys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
foreach ($key in $keys) {
    Get-ItemProperty -Path $key -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -and !$_.SystemComponent } | ForEach-Object {
            [pscustomobject]@{Name=$_.DisplayName; Version=$_.DisplayVersion; Location=$_.InstallLocation; Source=$key.Split(':')[0]}
        }
}
if (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue) {
    Get-AppxPackage | Where-Object { !$_.IsFramework -and !$_.IsResourcePackage } | ForEach-Object {
        [pscustomobject]@{Name=$_.Name; Version=$_.Version; Location=$_.InstallLocation; Source='Appx'}
    }
} else { Write-Warning 'Appx inventory unavailable' }

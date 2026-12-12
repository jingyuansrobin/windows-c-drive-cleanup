#requires -Version 7.2
$Catalog = [ordered]@{
    WizTree = @{
        Path='WizTree\WizTree64.exe'; Version='4.34'
        Url='https://diskanalyzer.com/files/wiztree_4_34_portable.zip'
        Hash='6CA08AF1B069754D82D4AABB0E9646C866D8527BA8988D4B4653B8A0922DAAB2'
    }
    Czkawka = @{
        Path='czkawka_cli.exe'; Version='12.0.2'
        Url='https://github.com/qarmin/czkawka/releases/download/12.0.2/windows_czkawka_cli.exe'
        Hash='EB7C2009D2DD49CF5202ACBD65370CAECE0A3F819B9515E727CEDB1EC088ED1A'
    }
    BCU = @{
        Path='BCUninstaller\win-x64\BCU-console.exe'; Version='6.3'
        Url='https://github.com/BCUninstaller/Bulk-Crap-Uninstaller/releases/download/v6.3/BCUninstaller_6.3.0_portable.7z'
        Hash='1AB75C8FDB88CFC8C05012EF21136F35E7C477BB58B7F69D7D3B4495179C5DC3'
    }
}
function Find-DiskTool($Name) {
    $relative=$Catalog[$Name].Path
    $candidate=Join-Path $ToolsRoot $relative
    if (Test-Path -LiteralPath $candidate -PathType Leaf) {return (Get-Item -LiteralPath $candidate).FullName}
    if ($ToolsRoot -eq "$env:LOCALAPPDATA\Programs\DiskAuditTools") {
        return (Get-Command (Split-Path $relative -Leaf) -CommandType Application -ErrorAction Ignore | Select-Object -First 1).Source
    }
}
function Invoke-DiskTool($Exe,[string[]]$Arguments,[int]$Timeout=300) {
    $info=[Diagnostics.ProcessStartInfo]::new($Exe)
    $info.WorkingDirectory=Split-Path $Exe
    $info.UseShellExecute=$false
    $info.CreateNoWindow=$true
    $info.RedirectStandardInput=$true
    $info.RedirectStandardOutput=$true
    $info.RedirectStandardError=$true
    foreach ($arg in $Arguments) {$info.ArgumentList.Add($arg)}
    $proc=[Diagnostics.Process]::Start($info)
    try {
        $proc.StandardInput.Close()
        $stdout=$proc.StandardOutput.ReadToEndAsync()
        $stderr=$proc.StandardError.ReadToEndAsync()
        if (!$proc.WaitForExit(1000*$Timeout)) {$proc.Kill($true); throw "Timeout: $Exe"}
        if ($proc.ExitCode) {throw "$Exe exit $($proc.ExitCode)"}
        if ($stderr.Result.Trim()) { Write-Warning "Tool reported diagnostics: $($stderr.Result.Substring(0,[math]::Min(240,$stderr.Result.Length)))" }
    } finally {$proc.Dispose()}
}

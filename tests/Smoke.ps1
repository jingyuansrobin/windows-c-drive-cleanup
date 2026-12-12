#requires -Version 7.2
$ErrorActionPreference='Stop'
$s="$PSScriptRoot/../scripts"
$root=[IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString()))).FullName
$a=Join-Path $root a
$b=Join-Path $root b
try {
    $null=New-Item -ItemType Directory -Path "$a/sub","$b/sub"
    foreach ($dir in @($a,$b)) {
        [IO.File]::WriteAllText("$dir/sub/[1].txt",'12345')
        [IO.File]::WriteAllText("$dir/item",'abc')
    }
    $scan=& "$s/Analyze-CDrive.ps1" -Root $a -Top 1
    if ($scan.Count -ne 3 -or $scan[1].Bytes -ne 5 -or $scan[2].Path -ne (Join-Path $a 'sub\[1].txt')) {throw 'Scan failed'}
    if ((& "$s/Test-Migration.ps1" $a $b).Verified -ne 2) {throw 'Verify failed'}
    [IO.File]::WriteAllText("$b/item",'xyz')
    try { & "$s/Test-Migration.ps1" $a $b; throw 'False match' } catch { if ($_.Exception.Message -notlike 'Mismatch:*') {throw} }
    [IO.File]::WriteAllText("$b/item",'abc')
    $link=Join-Path $a link
    $null=New-Item -ItemType Junction -Path $link -Target $b
    try {
        $scan=& "$s/Analyze-CDrive.ps1" -Root $a -WarningAction SilentlyContinue
        if (@($scan|Where-Object Kind -eq File).Count -ne 2) {throw 'Traversed junction'}
        try { & "$s/Test-Migration.ps1" $a $b; throw 'Accepted junction' } catch {if ($_.Exception.Message -notlike 'Link:*') {throw}}
    } finally { [IO.Directory]::Delete($link) }
    'PASS'
} finally {
    foreach ($dir in @($a,$b)) {
        [IO.File]::Delete("$dir/sub/[1].txt")
        [IO.File]::Delete("$dir/item")
        [IO.Directory]::Delete("$dir/sub")
        [IO.Directory]::Delete($dir)
    }
    [IO.Directory]::Delete($root)
}

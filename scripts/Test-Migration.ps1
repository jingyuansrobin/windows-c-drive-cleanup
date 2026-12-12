#requires -Version 7.2
param([Parameter(Mandatory)][string]$Source,[Parameter(Mandatory)][string]$Destination)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Files.ps1"
$a=Resolve-PlainFolder $Source
$b=Resolve-PlainFolder $Destination
$left=$a.FullName.TrimEnd('\')+'\'
$right=$b.FullName.TrimEnd('\')+'\'
if ($left.StartsWith($right,[StringComparison]::OrdinalIgnoreCase) -or
    $right.StartsWith($left,[StringComparison]::OrdinalIgnoreCase)) { throw 'Use separate folders' }
$index=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
Get-PlainFile $b -Strict | ForEach-Object {
    $index.Add([IO.Path]::GetRelativePath($b.FullName,$_.FullName),$_.FullName)
}
$count=0
Get-PlainFile $a -Strict | ForEach-Object {
    $name=[IO.Path]::GetRelativePath($a.FullName,$_.FullName)
    if (!$index.ContainsKey($name)) { throw "Missing: $name" }
    $hash=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash
    if ($hash -ne (Get-FileHash -LiteralPath $index[$name] -Algorithm SHA256).Hash) { throw "Mismatch: $name" }
    $count++
}
if (!$count) { throw 'No source files' }
[pscustomobject]@{Verified=$count; ExtraDestinationFiles=$index.Count-$count}

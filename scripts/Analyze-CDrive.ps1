#requires -Version 7.2
param([string[]]$Root = @('C:\'), [ValidateRange(1,200)][int]$Top = 20)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/Files.ps1"
foreach ($path in $Root) {
    $folder = Resolve-PlainFolder $path
    $totals = @{}
    $drive = [IO.DriveInfo]::new($folder.Root.FullName)
    [pscustomobject]@{Kind='Free'; Path=$drive.Name; Bytes=$drive.AvailableFreeSpace}
    $largest = [Collections.Generic.PriorityQueue[string,long]]::new()
    Get-PlainFile $folder | ForEach-Object {
        $child = [IO.Path]::GetRelativePath($folder.FullName, $_.FullName).Split('\')[0]
        $totals[$child] += [long]$_.Length
        $largest.Enqueue($_.FullName,$_.Length)
        if ($largest.Count -gt $Top) { [void]$largest.Dequeue() }
    }
    $totals.GetEnumerator() | Sort-Object Value -Descending -Top $Top | ForEach-Object {
        [pscustomobject]@{Kind='Entry'; Path=[IO.Path]::Combine($folder.FullName,$_.Key); Bytes=$_.Value}
    }
    $largest.UnorderedItems | Sort-Object Item2 -Descending | ForEach-Object {
        [pscustomobject]@{Kind='File'; Path=$_.Item1; Bytes=$_.Item2}
    }
}

#requires -Version 7.2
function Resolve-PlainFolder([string]$Path) {
    if ($Path -notmatch '^[a-zA-Z]:[\\/]') { throw "Use an absolute local path: $Path" }
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($item -isnot [IO.DirectoryInfo]) { throw "Expected directory: $Path" }
    for ($p = $item; $p; $p = $p.Parent) {
        if ($p.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked folder: $p" }
    }
    return $item
}

function Get-PlainFile([IO.DirectoryInfo]$Folder, [switch]$Strict) {
    $pending = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $pending.Push($Folder)
    while ($pending.Count) {
        $dir = $pending.Pop()
        try {
            if ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Link: $dir" }
            $items = $dir.GetFileSystemInfos()
        } catch {
            if ($Strict) { throw }
            Write-Warning "Skipped $dir ($($_.Exception.Message))"
            continue
        }
        foreach ($item in $items) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                if ($Strict) { throw "Link: $item" }
                Write-Warning "Skipped link: $item"
            } elseif ($item -is [IO.DirectoryInfo]) { $pending.Push($item) }
            else { $item }
        }
    }
}

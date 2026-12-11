function Get-CleanRoot([string]$Kind) {
    switch ($Kind) {
        'UserTemp' { $path=Join-Path $env:LOCALAPPDATA 'Temp' }
        'WindowsTemp' { $path=Join-Path $env:SystemRoot 'Temp' }
        'Prefetch' { $path=Join-Path $env:SystemRoot 'Prefetch' }
        default { throw 'Unknown cleaning target.' }
    }
    $path
}
function Get-PrismCleanItems([string]$Root) {
    if (!(Test-Path -LiteralPath $Root -PathType Container)) { return }
    $rootItem=Get-Item -LiteralPath $Root -Force
    # Reject a reparse point in any ancestor, not just the root.
    $ancestor=$rootItem
    while ($ancestor) { if ($ancestor.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Reparse point in target path: $($ancestor.FullName)" }; $ancestor=$ancestor.Parent }
    $stack=New-Object 'System.Collections.Generic.Stack[string]'; $stack.Push($rootItem.FullName)
    $directories=New-Object 'System.Collections.Generic.List[string]'
    while ($stack.Count) {
        $d=$stack.Pop()
        foreach ($item in @(Get-ChildItem -LiteralPath $d -Force -ErrorAction SilentlyContinue)) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($item.PSIsContainer) { $stack.Push($item.FullName); $directories.Add($item.FullName) } else { $item }
        }
    }
    # Directories are emitted after files, deepest first; never recursively delete them.
    foreach ($dir in ($directories | Sort-Object Length -Descending)) { Get-Item -LiteralPath $dir -Force -ErrorAction SilentlyContinue }
}
function Clear-PrismCache([string]$Kind) {
    $root=Get-CleanRoot $Kind; $items=@(Get-PrismCleanItems $root)
    $files=@($items | Where-Object { !$_.PSIsContainer }); $bytes=($files | Measure-Object Length -Sum).Sum
    Write-PrismLog ("$root : $($files.Count) files; {0:N2} MB estimated" -f ($bytes/1MB))
    if ($Kind -eq 'Prefetch') { Write-PrismLog 'Prefetch cleanup is not an FPS optimization; Windows may rebuild it.' }
    if (!$items.Count) { return }
    if (!(Confirm-Prism 'Permanently delete selected location contents? Close installers and other apps first')) { $script:ManualRequired=$true; return }
    $removed=0; $freed=0L; $skipped=0
    foreach ($i in $items) {
        try {
            $current=Get-Item -LiteralPath $i.FullName -Force -ErrorAction Stop
            $ancestor=$current; $safe=$true
            while ($ancestor) { if ($ancestor.Attributes -band [IO.FileAttributes]::ReparsePoint) { $safe=$false; break }; if ($ancestor -is [IO.DirectoryInfo]) { $ancestor=$ancestor.Parent } else { $ancestor=$ancestor.Directory } }
            if (!$safe -or !$current.FullName.StartsWith($root.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) { $skipped++; continue }
            if ($current.PSIsContainer) { if (@(Get-ChildItem -LiteralPath $current.FullName -Force -ErrorAction Stop).Count -eq 0) { [IO.Directory]::Delete($current.FullName,$false) } }
            else { $size=$current.Length; Remove-Item -LiteralPath $current.FullName -Force -ErrorAction Stop; $freed+=$size; $removed++ }
        } catch { $skipped++ }
    }
    Write-PrismLog ("Removed $removed files, skipped $skipped items, {0:N2} MB logical size." -f ($freed/1MB))
}

function Get-FileSha256 {
    param([Parameter(Mandatory)][string]$Path)
    $hash = Get-FileHash -LiteralPath $Path -Algorithm SHA256
    return $hash.Hash.ToLowerInvariant()
}

function Get-FreeBytes {
    param([Parameter(Mandatory)][string]$Path)
    try {
        $root = [System.IO.Path]::GetPathRoot($Path)
        $drive = [System.IO.DriveInfo]::new($root)
        return [int64]$drive.AvailableFreeSpace
    } catch {
        return [int64]::MaxValue
    }
}

function Test-ArchiveWritable {
    param([Parameter(Mandatory)][string]$Path)
    try {
        $stream = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        $stream.Dispose()
        return $true
    } catch {
        return $false
    }
}

function Find-GameFolders {
    param([Parameter(Mandatory)][string]$Path)
    $found = New-Object System.Collections.Generic.List[string]
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        return $found.ToArray()
    }
    if ((Test-Path -LiteralPath (Join-Path $Path 'packs.rpf') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $Path 'game_scarlett_master.exe') -PathType Leaf)) {
        $found.Add((Resolve-Path -LiteralPath $Path).Path)
    }
    foreach ($item in @(Get-ChildItem -LiteralPath $Path -Directory -ErrorAction SilentlyContinue)) {
        if ((Test-Path -LiteralPath (Join-Path $item.FullName 'packs.rpf') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $item.FullName 'game_scarlett_master.exe') -PathType Leaf)) {
            $found.Add($item.FullName)
        }
    }
    return $found.ToArray()
}

function Select-GameFolder {
    Add-Type -AssemblyName System.Windows.Forms | Out-Null
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Select the GTA VI game folder'
    $dialog.ShowNewFolderButton = $false
    if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
        return $null
    }
    return $dialog.SelectedPath
}

function Resolve-GameFolder {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = Select-GameFolder
        if ($null -eq $Path) {
            throw 'No folder selected.'
        }
    }
    $candidates = @(Find-GameFolders $Path)
    if ($candidates.Count -eq 1) {
        return $candidates[0]
    }
    if ($candidates.Count -eq 0) {
        throw 'packs.rpf and game_scarlett_master.exe were not found in the selected folder.'
    }
    throw 'More than one game folder was found. Select the exact folder that contains packs.rpf.'
}

function Get-ArchiveState {
    param([Parameter(Mandatory)][string]$ArchivePath, [Parameter(Mandatory)]$Manifest)
    $sha = Get-FileSha256 $ArchivePath
    if ($sha -eq $Manifest.target.original_sha256) {
        return 'Clean'
    }
    if ($sha -eq $Manifest.target.patched_sha256) {
        return 'Installed'
    }
    return 'Unknown'
}

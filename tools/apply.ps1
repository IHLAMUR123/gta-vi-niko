param(
    [ValidateSet('Install', 'Uninstall', 'Check')]
    [string]$Action = 'Install',
    [string]$GameDir = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'ui.ps1')
. (Join-Path $PSScriptRoot 'detect.ps1')
. (Join-Path $PSScriptRoot 'verify.ps1')

$root = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $root 'payload\manifest.json'
$payloadPath = Join-Path $root 'payload\ranges.bin'
$dataDir = Join-Path $env:LOCALAPPDATA 'gta-vi-niko'
$statePath = Join-Path $dataDir 'state.json'
$logPath = Join-Path $dataDir 'install.log'

New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

function Write-Log {
    param([string]$Message)
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    try {
        Add-Content -LiteralPath $logPath -Value $line -Encoding UTF8
    } catch {
    }
}

function Save-State {
    param([string]$Status, [string]$Archive)
    try {
        [ordered]@{
            Status = $Status
            Archive = $Archive
            Version = '1.0.0'
            Updated = (Get-Date).ToString('o')
        } | ConvertTo-Json | Set-Content -LiteralPath $statePath -Encoding UTF8
    } catch {
        Write-Log "state file could not be written: $($_.Exception.Message)"
    }
}

function Read-State {
    if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) {
        return $null
    }
    try {
        return Get-Content -LiteralPath $statePath -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        return $null
    }
}

function Restore-ArchiveRanges {
    param([string]$ArchivePath, $Manifest, [byte[]]$Payload)
    $stream = [System.IO.File]::Open($ArchivePath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
    try {
        foreach ($range in @($Manifest.ranges)) {
            $original = Get-RangeBytes $Payload ([int64]$range.original_offset) ([int64]$range.length)
            if ((Get-BytesSha256 $original) -ne $range.original_sha256) {
                throw 'Original payload range is corrupt.'
            }
            $stream.Position = [int64]$range.offset
            $stream.Write($original, 0, $original.Length)
            $stream.Flush()
        }
    } finally {
        $stream.Dispose()
    }
}

function Assert-Archive {
    param([string]$ArchivePath, $Manifest)
    if (-not (Test-Path -LiteralPath $ArchivePath -PathType Leaf)) {
        throw 'packs.rpf was not found in this folder.'
    }
    if ((Get-Item -LiteralPath $ArchivePath).Length -ne [int64]$Manifest.target.size) {
        throw 'packs.rpf size does not match the supported build.'
    }
    if (-not (Test-ArchiveWritable $ArchivePath)) {
        throw 'packs.rpf is locked. Close the game and try again.'
    }
}

function Recover-Incomplete {
    param([string]$ArchivePath, $Manifest, [byte[]]$Payload)
    $prior = Read-State
    if ($null -eq $prior -or $prior.Archive -ne $ArchivePath -or $prior.Status -notin @('installing', 'uninstalling')) {
        return
    }
    Write-Warn 'A previous run did not finish. Restoring a known state first.'
    Write-Log 'recovering previous incomplete operation'
    Restore-ArchiveRanges $ArchivePath $Manifest $Payload
    $sha = Get-FileSha256 $ArchivePath
    if ($sha -eq $Manifest.target.original_sha256) {
        Save-State 'clean' $ArchivePath
        Write-Ok 'Restored to the clean build.'
    } elseif ($sha -eq $Manifest.target.patched_sha256) {
        Save-State 'installed' $ArchivePath
        Write-Ok 'Restored to the installed build.'
    } else {
        throw 'Recovery could not verify the archive. No further changes were made.'
    }
}

function Restore-AfterFailure {
    param([string]$ArchivePath, $Manifest, [byte[]]$Payload)
    Write-Warn 'Restoring the original ranges.'
    try {
        Restore-ArchiveRanges $ArchivePath $Manifest $Payload
        if ((Get-FileSha256 $ArchivePath) -eq $Manifest.target.original_sha256) {
            Save-State 'clean' $ArchivePath
            Write-Ok 'Archive restored to the clean build.'
        } else {
            Save-State 'error' $ArchivePath
            Write-Fail 'Restore could not be verified. See the log.'
        }
    } catch {
        Save-State 'error' $ArchivePath
        Write-Fail "Restore failed: $($_.Exception.Message)"
        Write-Log "restore failed: $($_.Exception.Message)"
    }
}

function Install-Patch {
    param([string]$GameFolder, $Manifest, [byte[]]$Payload)
    $archive = Join-Path $GameFolder 'packs.rpf'

    Write-Step 2 4 'Checking archive'
    Assert-Archive $archive $Manifest
    Recover-Incomplete $archive $Manifest $Payload

    $sha = Get-FileSha256 $archive
    if ($sha -eq $Manifest.target.patched_sha256) {
        Write-Ok 'Already installed.'
        Write-Footer 'Nothing to do. The mod is already in place.' Green
        return 0
    }
    if ($sha -ne $Manifest.target.original_sha256) {
        throw "Unsupported archive. Expected clean SHA $($Manifest.target.original_sha256), found $sha."
    }
    Write-Ok 'Clean build detected.'

    $free = Get-FreeBytes $archive
    if ($free -lt ([int64]$Payload.Length + 32MB)) {
        throw 'Not enough free disk space.'
    }
    $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
    if (@($statuses | Where-Object { $_ -ne 'Original' }).Count -gt 0) {
        throw 'Archive ranges do not match the supported clean build.'
    }

    Write-Step 3 4 'Writing patch'
    Save-State 'installing' $archive
    try {
        $stream = [System.IO.File]::Open($archive, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        try {
            foreach ($range in @($Manifest.ranges)) {
                $patch = Get-RangeBytes $Payload ([int64]$range.patched_offset) ([int64]$range.length)
                if ((Get-BytesSha256 $patch) -ne $range.patched_sha256) {
                    throw 'Patched payload range is corrupt.'
                }
                $stream.Position = [int64]$range.offset
                $stream.Write($patch, 0, $patch.Length)
                $stream.Flush()
            }
        } finally {
            $stream.Dispose()
        }
        Write-Ok "$(@($Manifest.ranges).Count) ranges written."

        Write-Step 4 4 'Verifying'
        if ((Get-FileSha256 $archive) -ne $Manifest.target.patched_sha256) {
            throw 'Final archive hash mismatch.'
        }
        Write-Ok 'Archive hash matches the installed build.'
        Save-State 'installed' $archive
        Write-Log 'installed successfully'
        Write-Footer 'Installed. Start the game with your usual launcher.' Green
        return 0
    } catch {
        Write-Fail $_.Exception.Message
        Write-Log "install failed: $($_.Exception.Message)"
        Restore-AfterFailure $archive $Manifest $Payload
        throw
    }
}

function Uninstall-Patch {
    param([string]$GameFolder, $Manifest, [byte[]]$Payload)
    $archive = Join-Path $GameFolder 'packs.rpf'

    Write-Step 2 4 'Checking archive'
    Assert-Archive $archive $Manifest
    Recover-Incomplete $archive $Manifest $Payload

    $sha = Get-FileSha256 $archive
    if ($sha -eq $Manifest.target.original_sha256) {
        Write-Ok 'Already the clean build.'
        Write-Footer 'Nothing to do. The original head and hair are in place.' Green
        return 0
    }
    if ($sha -ne $Manifest.target.patched_sha256) {
        $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
        if ($statuses -contains 'Unknown') {
            throw 'Archive contains unknown changes. No changes were made.'
        }
        if ($statuses -notcontains 'Patched') {
            throw 'Archive is not the supported build. No changes were made.'
        }
    }
    Write-Ok 'Installed build detected.'

    Write-Step 3 4 'Restoring original ranges'
    Save-State 'uninstalling' $archive
    try {
        Restore-ArchiveRanges $archive $Manifest $Payload
        Write-Ok "$(@($Manifest.ranges).Count) ranges restored."

        Write-Step 4 4 'Verifying'
        if ((Get-FileSha256 $archive) -ne $Manifest.target.original_sha256) {
            throw 'Final archive hash mismatch.'
        }
        Write-Ok 'Archive hash matches the clean build.'
        Save-State 'clean' $archive
        Write-Log 'uninstalled successfully'
        Write-Footer 'Uninstalled. The original head and hair are back.' Green
        return 0
    } catch {
        Save-State 'error' $archive
        Write-Fail $_.Exception.Message
        Write-Log "uninstall failed: $($_.Exception.Message)"
        throw
    }
}

function Show-Check {
    param([string]$GameFolder, $Manifest, [byte[]]$Payload)
    $archive = Join-Path $GameFolder 'packs.rpf'
    $length = (Get-Item -LiteralPath $archive).Length
    Write-Row 'Game folder' $GameFolder
    Write-Row 'Archive' $archive
    Write-Row 'Size' ('{0:N0} bytes' -f $length)
    Write-Row 'Writable' ((Test-ArchiveWritable $archive).ToString())
    Write-Row 'Free space' ('{0:N1} GB' -f ((Get-FreeBytes $archive) / 1GB))

    if ($length -ne [int64]$Manifest.target.size) {
        Write-Row 'State' 'Unsupported size' Red
        Write-Footer 'This is not the supported build. Nothing was checked or changed.' Red
        return 0
    }

    $sha = Get-FileSha256 $archive
    Write-Row 'SHA-256' $sha
    if ($sha -eq $Manifest.target.original_sha256) {
        Write-Row 'State' 'Clean' White
    } elseif ($sha -eq $Manifest.target.patched_sha256) {
        Write-Row 'State' 'Installed' Green
    } else {
        Write-Row 'State' 'Unknown' Yellow
    }

    $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
    $original = @($statuses | Where-Object { $_ -eq 'Original' }).Count
    $patched = @($statuses | Where-Object { $_ -eq 'Patched' }).Count
    $unknown = @($statuses | Where-Object { $_ -eq 'Unknown' }).Count
    Write-Row 'Ranges' ("original $original, patched $patched, unknown $unknown")
    Write-Footer 'Check finished. Nothing was changed.' Cyan
    return 0
}

try {
    $title = switch ($Action) {
        'Install' { 'install' }
        'Uninstall' { 'uninstall' }
        'Check' { 'check' }
    }
    Write-Header $title

    $manifest = Get-Manifest $manifestPath
    $payload = Get-Payload $payloadPath $manifest

    if ($Action -ne 'Check') {
        Write-Step 1 4 'Game folder'
        if ([string]::IsNullOrWhiteSpace($GameDir)) {
            Write-Detail 'Choose the folder in the window that opens.'
        }
    }
    $game = Resolve-GameFolder $GameDir
    if ($Action -ne 'Check') {
        Write-Detail $game
    }

    switch ($Action) {
        'Install' { exit (Install-Patch $game $manifest $payload) }
        'Uninstall' { exit (Uninstall-Patch $game $manifest $payload) }
        'Check' { exit (Show-Check $game $manifest $payload) }
    }
} catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    Write-Fail $_.Exception.Message
    Write-Footer "Stopped. Log: $logPath" Red
    exit 1
}

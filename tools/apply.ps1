param(
    [ValidateSet('Install', 'Uninstall', 'Check')]
    [string]$Action = 'Install',
    [string]$GameDir = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'detect.ps1')
. (Join-Path $PSScriptRoot 'verify.ps1')

$root = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $root 'payload\manifest.json'
$payloadPath = Join-Path $root 'payload\ranges.bin'
$dataDir = Join-Path $env:LOCALAPPDATA 'NikoHead'
$statePath = Join-Path $dataDir 'state.json'
$logPath = Join-Path $dataDir 'install.log'

try {
    New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
} catch {
}

function Write-Log {
    param([string]$Message)
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    try {
        Add-Content -LiteralPath $logPath -Value $line -Encoding UTF8
    } catch {
    }
    Write-Host $Message
}

function Save-State {
    param([string]$Status, [string]$Archive)
    try {
        $state = [ordered]@{
            Status = $Status
            Archive = $Archive
            Version = '1.0.0'
            Updated = (Get-Date).ToString('o')
        }
        $state | ConvertTo-Json | Set-Content -LiteralPath $statePath -Encoding UTF8
    } catch {
        Write-Log "Warning: state file could not be written: $($_.Exception.Message)"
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

function Recover-Incomplete {
    param([string]$ArchivePath, $Manifest, [byte[]]$Payload)
    $prior = Read-State
    if ($null -eq $prior) {
        return
    }
    if ($prior.Archive -ne $ArchivePath) {
        return
    }
    if ($prior.Status -notin @('installing', 'uninstalling')) {
        return
    }
    Write-Log 'Recovering a previous incomplete operation...'
    Restore-ArchiveRanges $ArchivePath $Manifest $Payload
    $sha = Get-FileSha256 $ArchivePath
    if ($sha -eq $Manifest.target.original_sha256) {
        Save-State 'clean' $ArchivePath
        Write-Log 'Recovered to the clean archive.'
    } elseif ($sha -eq $Manifest.target.patched_sha256) {
        Save-State 'installed' $ArchivePath
        Write-Log 'Recovered to the installed archive.'
    } else {
        throw 'Recovery could not verify the archive. No further changes were made.'
    }
}

function Install {
    param([string]$GameFolder, $Manifest, [byte[]]$Payload)
    $archive = Join-Path $GameFolder 'packs.rpf'
    $exe = Join-Path $GameFolder 'game_scarlett_master.exe'
    if (-not (Test-Path -LiteralPath $archive -PathType Leaf)) {
        throw 'packs.rpf was not found.'
    }
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
        throw 'game_scarlett_master.exe was not found. Select the game build folder.'
    }
    if ((Get-Item -LiteralPath $archive).Length -ne [int64]$Manifest.target.size) {
        throw 'packs.rpf size does not match the supported build.'
    }
    if (-not (Test-ArchiveWritable $archive)) {
        throw 'packs.rpf is locked. Close the game and try again.'
    }

    Recover-Incomplete $archive $Manifest $Payload

    $sha = Get-FileSha256 $archive
    if ($sha -eq $Manifest.target.patched_sha256) {
        Write-Log 'Already installed.'
        return 0
    }
    if ($sha -ne $Manifest.target.original_sha256) {
        throw "Unsupported archive. Expected clean SHA $($Manifest.target.original_sha256), found $sha."
    }

    $free = Get-FreeBytes $archive
    $needed = [int64]$Payload.Length + 32MB
    if ($free -lt $needed) {
        throw 'Not enough free disk space.'
    }

    $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
    foreach ($status in $statuses) {
        if ($status -ne 'Original') {
            throw 'Archive ranges do not match the supported clean build.'
        }
    }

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

        $final = Get-FileSha256 $archive
        if ($final -ne $Manifest.target.patched_sha256) {
            throw 'Final archive hash mismatch.'
        }
        Save-State 'installed' $archive
        Write-Log 'Installed successfully.'
        return 0
    } catch {
        try {
            Restore-ArchiveRanges $archive $Manifest $Payload
            $restored = Get-FileSha256 $archive
            if ($restored -eq $Manifest.target.original_sha256) {
                Save-State 'clean' $archive
                Write-Log 'Installation failed and the archive was restored.'
            } else {
                Save-State 'error' $archive
                Write-Log 'Installation failed and the automatic restore could not verify the archive.'
            }
        } catch {
            Save-State 'error' $archive
            Write-Log "Installation failed and the automatic restore failed: $($_.Exception.Message)"
        }
        throw
    }
}

function Uninstall {
    param([string]$GameFolder, $Manifest, [byte[]]$Payload)
    $archive = Join-Path $GameFolder 'packs.rpf'
    if (-not (Test-Path -LiteralPath $archive -PathType Leaf)) {
        throw 'packs.rpf was not found.'
    }
    if ((Get-Item -LiteralPath $archive).Length -ne [int64]$Manifest.target.size) {
        throw 'packs.rpf size does not match the supported build.'
    }
    if (-not (Test-ArchiveWritable $archive)) {
        throw 'packs.rpf is locked. Close the game and try again.'
    }

    Recover-Incomplete $archive $Manifest $Payload

    $sha = Get-FileSha256 $archive
    if ($sha -eq $Manifest.target.original_sha256) {
        Write-Log 'Already clean.'
        return 0
    }

    if ($sha -ne $Manifest.target.patched_sha256) {
        $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
        if ($statuses -contains 'Unknown') {
            throw 'Archive contains unknown changes. No changes were made.'
        }
        if ($statuses -notcontains 'Patched') {
            throw 'Archive is not the supported clean build. No changes were made.'
        }
    }

    Save-State 'uninstalling' $archive
    try {
        Restore-ArchiveRanges $archive $Manifest $Payload
        $final = Get-FileSha256 $archive
        if ($final -ne $Manifest.target.original_sha256) {
            throw 'Final archive hash mismatch.'
        }
        Save-State 'clean' $archive
        Write-Log 'Uninstalled successfully.'
        return 0
    } catch {
        Save-State 'error' $archive
        throw
    }
}

function Check {
    param([string]$GameFolder, $Manifest, [byte[]]$Payload)
    $archive = Join-Path $GameFolder 'packs.rpf'
    $length = (Get-Item -LiteralPath $archive).Length
    if ($length -ne [int64]$Manifest.target.size) {
        Write-Host 'Niko Head'
        Write-Host "Game folder : $GameFolder"
        Write-Host "Archive     : $archive"
        Write-Host "Size        : $length"
        Write-Host 'State       : Unsupported size'
        Write-Host 'Ranges      : not checked'
        Write-Host "Writable    : $(Test-ArchiveWritable $archive)"
        Write-Host "Free space  : $(Get-FreeBytes $archive)"
        Write-Host 'Payload     : OK'
        return 0
    }
    $sha = Get-FileSha256 $archive
    if ($sha -eq $Manifest.target.original_sha256) {
        $state = 'Clean'
    } elseif ($sha -eq $Manifest.target.patched_sha256) {
        $state = 'Installed'
    } else {
        $state = 'Unknown'
    }
    $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
    $original = @($statuses | Where-Object { $_ -eq 'Original' }).Count
    $patched = @($statuses | Where-Object { $_ -eq 'Patched' }).Count
    $unknown = @($statuses | Where-Object { $_ -eq 'Unknown' }).Count
    $writable = Test-ArchiveWritable $archive
    $free = Get-FreeBytes $archive

    Write-Host 'Niko Head'
    Write-Host "Game folder : $GameFolder"
    Write-Host "Archive     : $archive"
    Write-Host "Size        : $length"
    Write-Host "SHA-256     : $sha"
    Write-Host "State       : $state"
    Write-Host "Ranges      : original=$original patched=$patched unknown=$unknown"
    Write-Host "Writable    : $writable"
    Write-Host "Free space  : $free"
    Write-Host "Payload     : OK"
    return 0
}

try {
    $manifest = Get-Manifest $manifestPath
    $payload = Get-Payload $payloadPath $manifest
    $game = Resolve-GameFolder $GameDir

    switch ($Action) {
        'Install' {
            exit (Install $game $manifest $payload)
        }
        'Uninstall' {
            exit (Uninstall $game $manifest $payload)
        }
        'Check' {
            exit (Check $game $manifest $payload)
        }
    }
} catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    exit 1
}

param(
    [ValidateSet('Install', 'Uninstall', 'Check')]
    [string]$Action = 'Install',
    [string]$GameDir = '',
    [string]$Language = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
} catch {
}

. (Join-Path $PSScriptRoot 'ui.ps1')
. (Join-Path $PSScriptRoot 'detect.ps1')
. (Join-Path $PSScriptRoot 'verify.ps1')

$root = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $root 'payload\manifest.json'
$payloadPath = Join-Path $root 'payload\ranges.bin'
$dataDir = Join-Path $env:LOCALAPPDATA 'gta-vi-niko'
$statePath = Join-Path $dataDir 'state.json'
$logPath = Join-Path $dataDir 'install.log'
$languagePath = Join-Path $dataDir 'language.txt'
$languageCodes = @('en', 'tr', 'es', 'de', 'fr', 'pt', 'it', 'ru')

New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

function Write-Log {
    param([string]$Message)
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    try {
        Add-Content -LiteralPath $logPath -Value $line -Encoding UTF8
    } catch {
    }
}

function Read-Language {
    param([string]$Code)
    return Get-Content -LiteralPath (Join-Path $PSScriptRoot "lang\$Code.json") -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Select-Language {
    param([string]$Requested)
    if ($Requested) {
        if ($languageCodes -notcontains $Requested) {
            throw "Unknown language code: $Requested"
        }
        return $Requested
    }
    if (Test-Path -LiteralPath $languagePath -PathType Leaf) {
        $saved = (Get-Content -LiteralPath $languagePath -Raw -Encoding UTF8).Trim()
        if ($languageCodes -contains $saved) {
            return $saved
        }
    }

    Write-Host '  Choose a language'
    Write-Host ''
    for ($i = 0; $i -lt $languageCodes.Count; $i++) {
        $name = (Read-Language $languageCodes[$i]).name
        Write-Host ('  {0,2}  {1}' -f ($i + 1), $name)
    }
    Write-Host ''

    for ($attempt = 1; $attempt -le 3; $attempt++) {
        $answer = (Read-Host '  Language (1-8)').Trim()
        $number = 0
        if ([int]::TryParse($answer, [ref]$number) -and $number -ge 1 -and $number -le $languageCodes.Count) {
            $code = $languageCodes[$number - 1]
            Set-Content -LiteralPath $languagePath -Value $code -Encoding ASCII
            return $code
        }
        Write-Host ('  Type a number from 1 to {0}.' -f $languageCodes.Count) -ForegroundColor Yellow
    }
    return 'en'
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
                throw $T.fail_original_corrupt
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
        throw $T.fail_not_found
    }
    if ((Get-Item -LiteralPath $ArchivePath).Length -ne [int64]$Manifest.target.size) {
        throw $T.fail_size
    }
    if (-not (Test-ArchiveWritable $ArchivePath)) {
        throw $T.fail_locked
    }
}

function Recover-Incomplete {
    param([string]$ArchivePath, $Manifest, [byte[]]$Payload)
    $prior = Read-State
    if ($null -eq $prior -or $prior.Archive -ne $ArchivePath -or $prior.Status -notin @('installing', 'uninstalling')) {
        return
    }
    Write-Warn $T.warn_previous
    Write-Log 'recovering previous incomplete operation'
    Restore-ArchiveRanges $ArchivePath $Manifest $Payload
    $sha = Get-FileSha256 $ArchivePath
    if ($sha -eq $Manifest.target.original_sha256) {
        Save-State 'clean' $ArchivePath
        Write-Ok $T.ok_recovered_clean
    } elseif ($sha -eq $Manifest.target.patched_sha256) {
        Save-State 'installed' $ArchivePath
        Write-Ok $T.ok_recovered_installed
    } else {
        throw $T.fail_recovery
    }
}

function Restore-AfterFailure {
    param([string]$ArchivePath, $Manifest, [byte[]]$Payload)
    Write-Warn $T.warn_restoring
    try {
        Restore-ArchiveRanges $ArchivePath $Manifest $Payload
        if ((Get-FileSha256 $ArchivePath) -eq $Manifest.target.original_sha256) {
            Save-State 'clean' $ArchivePath
            Write-Ok $T.ok_archive_restored
        } else {
            Save-State 'error' $ArchivePath
            Write-Fail $T.fail_restore_unverified
        }
    } catch {
        Save-State 'error' $ArchivePath
        Write-Fail ($T.fail_restore -f $_.Exception.Message)
        Write-Log "restore failed: $($_.Exception.Message)"
    }
}

function Install-Patch {
    param([string]$GameFolder, $Manifest, [byte[]]$Payload)
    $archive = Join-Path $GameFolder 'packs.rpf'

    Write-Step 2 4 $T.step_archive
    Assert-Archive $archive $Manifest
    Recover-Incomplete $archive $Manifest $Payload

    $sha = Get-FileSha256 $archive
    if ($sha -eq $Manifest.target.patched_sha256) {
        Write-Ok $T.ok_already_installed
        Write-Footer $T.footer_already_installed Green
        return 0
    }
    if ($sha -ne $Manifest.target.original_sha256) {
        throw ($T.fail_unsupported -f $Manifest.target.original_sha256, $sha)
    }
    Write-Ok $T.ok_clean

    if ((Get-FreeBytes $archive) -lt ([int64]$Payload.Length + 32MB)) {
        throw $T.fail_space
    }
    $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
    if (@($statuses | Where-Object { $_ -ne 'Original' }).Count -gt 0) {
        throw $T.fail_ranges
    }

    Write-Step 3 4 $T.step_write
    Save-State 'installing' $archive
    try {
        $stream = [System.IO.File]::Open($archive, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        try {
            foreach ($range in @($Manifest.ranges)) {
                $patch = Get-RangeBytes $Payload ([int64]$range.patched_offset) ([int64]$range.length)
                if ((Get-BytesSha256 $patch) -ne $range.patched_sha256) {
                    throw $T.fail_patch_corrupt
                }
                $stream.Position = [int64]$range.offset
                $stream.Write($patch, 0, $patch.Length)
                $stream.Flush()
            }
        } finally {
            $stream.Dispose()
        }
        Write-Ok ($T.ok_written -f @($Manifest.ranges).Count)

        Write-Step 4 4 $T.step_verify
        if ((Get-FileSha256 $archive) -ne $Manifest.target.patched_sha256) {
            throw $T.fail_final
        }
        Write-Ok $T.ok_hash_installed
        Save-State 'installed' $archive
        Write-Log 'installed successfully'
        Write-Footer $T.footer_installed Green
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

    Write-Step 2 4 $T.step_archive
    Assert-Archive $archive $Manifest
    Recover-Incomplete $archive $Manifest $Payload

    $sha = Get-FileSha256 $archive
    if ($sha -eq $Manifest.target.original_sha256) {
        Write-Ok $T.ok_already_clean
        Write-Footer $T.footer_already_clean Green
        return 0
    }
    if ($sha -ne $Manifest.target.patched_sha256) {
        $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
        if ($statuses -contains 'Unknown') {
            throw $T.fail_unknown_changes
        }
        if ($statuses -notcontains 'Patched') {
            throw $T.fail_not_supported
        }
    }
    Write-Ok $T.ok_installed_detected

    Write-Step 3 4 $T.step_restore
    Save-State 'uninstalling' $archive
    try {
        Restore-ArchiveRanges $archive $Manifest $Payload
        Write-Ok ($T.ok_restored -f @($Manifest.ranges).Count)

        Write-Step 4 4 $T.step_verify
        if ((Get-FileSha256 $archive) -ne $Manifest.target.original_sha256) {
            throw $T.fail_final
        }
        Write-Ok $T.ok_hash_clean
        Save-State 'clean' $archive
        Write-Log 'uninstalled successfully'
        Write-Footer $T.footer_uninstalled Green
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
    Write-Row $T.row_game $GameFolder
    Write-Row $T.row_archive $archive
    Write-Row $T.row_size (('{0:N0} ' -f $length) + $T.bytes)
    Write-Row $T.row_writable $(if (Test-ArchiveWritable $archive) { $T.yes } else { $T.no })
    Write-Row $T.row_free ('{0:N1} GB' -f ((Get-FreeBytes $archive) / 1GB))

    if ($length -ne [int64]$Manifest.target.size) {
        Write-Row $T.row_state $T.state_unsupported Red
        Write-Footer $T.footer_unsupported Red
        return 0
    }

    $sha = Get-FileSha256 $archive
    Write-Row $T.row_sha $sha
    if ($sha -eq $Manifest.target.original_sha256) {
        Write-Row $T.row_state $T.state_clean White
    } elseif ($sha -eq $Manifest.target.patched_sha256) {
        Write-Row $T.row_state $T.state_installed Green
    } else {
        Write-Row $T.row_state $T.state_unknown Yellow
    }

    $statuses = @(Get-RangeStatus $archive $Manifest $Payload)
    $original = @($statuses | Where-Object { $_ -eq 'Original' }).Count
    $patched = @($statuses | Where-Object { $_ -eq 'Patched' }).Count
    $unknown = @($statuses | Where-Object { $_ -eq 'Unknown' }).Count
    Write-Row $T.row_ranges ($T.ranges_value -f $original, $patched, $unknown)
    Write-Footer $T.footer_check Cyan
    return 0
}

$exitCode = 1
try {
    $code = Select-Language $Language
    $T = Read-Language $code
    Set-UiTags $T

    $titles = @{ Install = $T.title_install; Uninstall = $T.title_uninstall; Check = $T.title_check }
    Write-Header $titles[$Action]

    try {
        $manifest = Get-Manifest $manifestPath
        $payload = Get-Payload $payloadPath $manifest
    } catch {
        Write-Log "payload error: $($_.Exception.Message)"
        throw $T.fail_payload
    }

    if ($Action -ne 'Check') {
        Write-Step 1 4 $T.step_game
        if ([string]::IsNullOrWhiteSpace($GameDir)) {
            Write-Detail $T.choose_folder
        }
    }
    $game = Resolve-GameFolder $GameDir
    if ($Action -ne 'Check') {
        Write-Detail $game
    }

    $exitCode = switch ($Action) {
        'Install' { Install-Patch $game $manifest $payload }
        'Uninstall' { Uninstall-Patch $game $manifest $payload }
        'Check' { Show-Check $game $manifest $payload }
    }
} catch {
    if ($null -eq $T) {
        $T = Read-Language 'en'
        Set-UiTags $T
    }
    Write-Log "ERROR: $($_.Exception.Message)"
    Write-Fail $_.Exception.Message
    Write-Footer ($T.fail_stopped -f $logPath) Red
    $exitCode = 1
}

Write-Host ''
Write-Host ('  ' + $T.close) -ForegroundColor DarkGray
if (-not [Console]::IsInputRedirected) {
    [void][Console]::ReadKey($true)
}
exit $exitCode

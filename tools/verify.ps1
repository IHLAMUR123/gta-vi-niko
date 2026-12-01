function Get-BytesSha256 {
    param([Parameter(Mandatory)][byte[]]$Bytes)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '').ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Get-Manifest {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Manifest not found: $Path"
    }
    $manifest = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($manifest.format -ne 1) {
        throw 'Unsupported manifest format.'
    }
    if ($manifest.mod -ne 'gta-vi-niko') {
        throw 'Unexpected mod name in manifest.'
    }
    if ($manifest.target.archive -ne 'packs.rpf') {
        throw 'Unexpected archive name in manifest.'
    }
    if ($manifest.payload.file -ne 'ranges.bin') {
        throw 'Unexpected payload file name in manifest.'
    }
    if ([int64]$manifest.target.size -le 0) {
        throw 'Invalid archive size in manifest.'
    }
    $expected = '^[0-9a-f]{64}$'
    foreach ($name in @('original_sha256', 'patched_sha256')) {
        $value = $manifest.target.$name
        if ($value -notmatch $expected) {
            throw "Invalid $name in manifest."
        }
    }
    if ($manifest.payload.sha256 -notmatch $expected) {
        throw 'Invalid payload sha256 in manifest.'
    }
    $ranges = @($manifest.ranges)
    if ($ranges.Count -eq 0) {
        throw 'Manifest has no ranges.'
    }
    $lastEnd = [int64]0
    foreach ($range in $ranges) {
        $offset = [int64]$range.offset
        $length = [int64]$range.length
        if ($offset -lt 0 -or $length -le 0 -or ($offset + $length) -gt [int64]$manifest.target.size) {
            throw 'Range outside archive bounds.'
        }
        if ($offset -lt $lastEnd) {
            throw 'Ranges overlap or are not sorted.'
        }
        $lastEnd = $offset + $length
        if ($range.original_sha256 -notmatch $expected -or $range.patched_sha256 -notmatch $expected) {
            throw 'Invalid range hash in manifest.'
        }
        foreach ($name in @('original_offset', 'patched_offset')) {
            $value = [int64]$range.$name
            if ($value -lt 0) {
                throw 'Invalid range payload offset in manifest.'
            }
        }
    }
    return $manifest
}

function Get-Payload {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)]$Manifest)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Payload not found: $Path"
    }
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $sha = Get-BytesSha256 $bytes
    if ($sha -ne $Manifest.payload.sha256) {
        throw 'Payload hash mismatch.'
    }
    foreach ($range in @($Manifest.ranges)) {
        $length = [int64]$range.length
        if (([int64]$range.original_offset + $length) -gt $bytes.Length) {
            throw 'Original payload range is out of bounds.'
        }
        if (([int64]$range.patched_offset + $length) -gt $bytes.Length) {
            throw 'Patched payload range is out of bounds.'
        }
    }
    return ,$bytes
}

function Get-RangeBytes {
    param([Parameter(Mandatory)][byte[]]$Payload, [Parameter(Mandatory)][int64]$Offset, [Parameter(Mandatory)][int64]$Length)
    $result = New-Object byte[] ([int]$Length)
    [System.Buffer]::BlockCopy($Payload, [int]$Offset, $result, 0, [int]$Length)
    return ,$result
}

function Get-RangeStatus {
    param([Parameter(Mandatory)][string]$ArchivePath, [Parameter(Mandatory)]$Manifest, [Parameter(Mandatory)][byte[]]$Payload)
    $stream = [System.IO.File]::Open($ArchivePath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    try {
        $status = New-Object System.Collections.Generic.List[string]
        foreach ($range in @($Manifest.ranges)) {
            $length = [int]$range.length
            $current = New-Object byte[] $length
            $stream.Position = [int64]$range.offset
            $read = 0
            while ($read -lt $length) {
                $count = $stream.Read($current, $read, $length - $read)
                if ($count -le 0) {
                    throw 'Short read from archive.'
                }
                $read += $count
            }
            $sha = Get-BytesSha256 $current
            if ($sha -eq $range.original_sha256) {
                $status.Add('Original')
            } elseif ($sha -eq $range.patched_sha256) {
                $status.Add('Patched')
            } else {
                $status.Add('Unknown')
            }
        }
        return $status.ToArray()
    } finally {
        $stream.Dispose()
    }
}

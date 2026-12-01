function Write-Header {
    param([string]$Title)
    Write-Host ''
    Write-Host ' GTA VI NIKO ' -NoNewline -ForegroundColor Black -BackgroundColor Yellow
    Write-Host (' ' + $Title.ToUpperInvariant()) -ForegroundColor White
    Write-Host (' ' + ('-' * 44)) -ForegroundColor DarkGray
    Write-Host ''
}

function Write-Step {
    param([int]$Index, [int]$Total, [string]$Text)
    Write-Host ('  [{0}/{1}] ' -f $Index, $Total) -NoNewline -ForegroundColor DarkGray
    Write-Host $Text -ForegroundColor Cyan
}

function Write-Detail {
    param([string]$Text)
    Write-Host ('         ' + $Text) -ForegroundColor DarkGray
}

function Write-Ok {
    param([string]$Text)
    Write-Host '    OK ' -NoNewline -ForegroundColor Green
    Write-Host $Text
}

function Write-Warn {
    param([string]$Text)
    Write-Host '  WARN ' -NoNewline -ForegroundColor Yellow
    Write-Host $Text
}

function Write-Fail {
    param([string]$Text)
    Write-Host '  FAIL ' -NoNewline -ForegroundColor Red
    Write-Host $Text
}

function Write-Row {
    param([string]$Label, [string]$Value, [ConsoleColor]$Color = [ConsoleColor]::White)
    Write-Host ('  {0,-12}' -f $Label) -NoNewline -ForegroundColor DarkGray
    Write-Host $Value -ForegroundColor $Color
}

function Write-Footer {
    param([string]$Text, [ConsoleColor]$Color = [ConsoleColor]::Green)
    Write-Host ''
    Write-Host ('  ' + $Text) -ForegroundColor $Color
    Write-Host ''
}

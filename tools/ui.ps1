$script:Tags = @{ ok = 'OK'; warn = 'WARN'; fail = 'FAIL' }

function Set-UiTags {
    param($Language)
    $script:Tags = @{ ok = $Language.tag_ok; warn = $Language.tag_warn; fail = $Language.tag_fail }
}

function Write-Header {
    param([string]$Title)
    Write-Host ''
    Write-Host ' GTA VI Niko Bellic Face Swapper ' -NoNewline -ForegroundColor White -BackgroundColor DarkCyan
    Write-Host (' ' + $Title) -ForegroundColor White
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
    Write-Host ('  {0,-6} ' -f $script:Tags.ok) -NoNewline -ForegroundColor Green
    Write-Host $Text
}

function Write-Warn {
    param([string]$Text)
    Write-Host ('  {0,-6} ' -f $script:Tags.warn) -NoNewline -ForegroundColor Yellow
    Write-Host $Text
}

function Write-Fail {
    param([string]$Text)
    Write-Host ('  {0,-6} ' -f $script:Tags.fail) -NoNewline -ForegroundColor Red
    Write-Host $Text
}

function Write-Row {
    param([string]$Label, [string]$Value, [ConsoleColor]$Color = [ConsoleColor]::White)
    Write-Host ('  {0,-14}' -f $Label) -NoNewline -ForegroundColor DarkGray
    Write-Host $Value -ForegroundColor $Color
}

function Write-Footer {
    param([string]$Text, [ConsoleColor]$Color = [ConsoleColor]::Green)
    Write-Host ''
    Write-Host ('  ' + $Text) -ForegroundColor $Color
    Write-Host ''
}

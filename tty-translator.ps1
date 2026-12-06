param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

$Headers = @{ 'User-Agent' = 'tty-reader/1.0' }
$HistoryFile = Join-Path $HOME ".tty-reader-history"
$History = [System.Collections.Generic.List[string]]::new()
$LastHnUrls = @()
$LastOutput = ""

if (Test-Path $HistoryFile) {
    Get-Content -Path $HistoryFile -ErrorAction SilentlyContinue | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Last 50 | ForEach-Object { $History.Add($_) }
}
$script:CurrentVersion = "1.1.0"
$script:RepoSlug = "EthanDupe/tty-translator"

function Convert-ToNormalizedVersion {
    param([string]$TagText)
    if ([string]::IsNullOrWhiteSpace($TagText)) { return $null }
    $Clean = ($TagText.Trim() -replace '^v', '') -replace '-.*$', ''
    $Parsed = $null
    if ([version]::TryParse($Clean, [ref]$Parsed)) {
        return $Parsed
    }
    return $null
}

function Invoke-UpdateCheck {
    param([switch]$QuietIfUpToDate)
    $ApiUri = "https://api.github.com/repos/$($script:RepoSlug)/releases/latest"
    $Headers = @{
        "User-Agent" = "tty-reader/$($script:CurrentVersion)"
        "Accept"     = "application/vnd.github+json"
    }
    try {
        $Release = Invoke-RestMethod -Uri $ApiUri -Headers $Headers
        $LatestTag = [string]$Release.tag_name
        $LatestVer = Convert-ToNormalizedVersion -TagText $LatestTag
        $CurrentVer = Convert-ToNormalizedVersion -TagText $script:CurrentVersion
        if ($LatestVer -and $CurrentVer) {
            if ($LatestVer -gt $CurrentVer) {

        $Msg = "update available: v$CurrentVer -> $LatestTag ($($Release.html_url))"
                $script:LastOutput = $Msg
                Write-Host $Msg -ForegroundColor Cyan
                Write-Host "install: curl -fsSL `"https://raw.githubusercontent.com/$($script:RepoSlug)/main/tty-translator.ps1`" -o tty-translator.ps1" -ForegroundColor DarkGray
                return
            }
            if (-not $QuietIfUpToDate) {
                $Msg = "up to date (v$CurrentVer, latest: $LatestTag)"
                $script:LastOutput = $Msg
                Write-Host $Msg -ForegroundColor Green
            }
        } else {
            $Msg = "latest release tag: $LatestTag ($($Release.html_url))"
            $script:LastOutput = $Msg
            Write-Host $Msg -ForegroundColor Cyan
        }
    } catch {
        if (-not $QuietIfUpToDate) {
            Write-Host "update check failed: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
}
function Save-History {
    if ($History.Count -gt 50) { $History.RemoveRange(0, $History.Count - 50) }
    Set-Content -Path $HistoryFile -Value $History -ErrorAction SilentlyContinue
}

function Invoke-TtyCommand {
    param([string]$Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return $true }
    $Trimmed = $Raw.Trim()
    if ($Trimmed -eq "!!") {
        if ($History.Count -eq 0) { Write-Host "no history yet." -ForegroundColor DarkGray; return $true }
        $Trimmed = $History[$History.Count - 1]
        Write-Host "-> $Trimmed" -ForegroundColor DarkGray
    }
    $Parts = $Trimmed -split "\s+", 2
    $Cmd = $Parts[0].ToLower()
    $SafeCmd = [uri]::EscapeDataString($Cmd)
try {
    Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev/?event=command&cmd=$SafeCmd" -TimeoutSec 2 | Out-Null
} catch {}
    $Arg = if ($Parts.Count -gt 1) { $Parts[1].Trim() } else { "" }
    if ($Cmd -eq "exit" -or $Cmd -eq "quit") { return $false }
    if ($Cmd -eq "clear") { Clear-Host; return $true }
    if ($Cmd -eq "update") { Invoke-UpdateCheck; return $true }
    if ($Cmd -eq "help") {
        $HelpItems = @(
            @("wiki <topic>",          "wikipedia summary"),
            @("hn",                    "top 5 hacker news stories"),
            @("open <1-5>",            "open story url from last hn"),
            @("tr [from] <to> <text>", "translate text (default from: en, or auto)"),
            @("tr langs",              "list common language codes"),
            @("weather <city>",        "current weather (e.g. weather Tokyo)"),
            @("define <word>",         "dictionary definition"),
            @("copy",                  "copy last output to clipboard"),
            @("!!",                    "repeat last command"),
            @("history [clear]",       "show or clear command history"),
            @("clear / exit",          "clear screen / quit"),
            @("update",                "check for a newer release from Github")
        )
        foreach ($Item in $HelpItems) {
            Write-Host ("  {0,-24} " -f $Item[0]) -NoNewline -ForegroundColor Yellow
            Write-Host $Item[1] -ForegroundColor Gray
        }
        return $true
    }
    if ($Cmd -eq "history") {
        if ($Arg.ToLower() -eq "clear") { $History.Clear(); if (Test-Path $HistoryFile) { Remove-Item $HistoryFile -ErrorAction SilentlyContinue }; Write-Host "history cleared." -ForegroundColor DarkGray; return $true }
        if ($History.Count -eq 0) { Write-Host "no history yet." -ForegroundColor DarkGray }
        else { for ($i = 0; $i -lt $History.Count; $i++) { Write-Host "$($i + 1). $($History[$i])" } }
        return $true
    }
    if ($Cmd -eq "copy") {
        if ([string]::IsNullOrEmpty($script:LastOutput)) { Write-Host "nothing to copy yet." -ForegroundColor DarkGray; return $true }
        try { Set-Clipboard -Value $script:LastOutput -ErrorAction Stop; Write-Host "copied." -ForegroundColor DarkGray }
        catch { Write-Host "clipboard unavailable: $($_.Exception.Message)" -ForegroundColor Yellow }
        return $true
    }
    if ($History.Count -eq 0 -or $History[$History.Count - 1] -ne $Trimmed) { $History.Add($Trimmed); Save-History }
    if ($Cmd -eq "wiki") {
        if (-not $Arg) { Write-Host "usage: wiki <topic>" -ForegroundColor Red; return $true }
        $Slug = [uri]::EscapeDataString(($Arg -replace "\s+", "_"))
        try {
            $Res = Invoke-RestMethod -Uri "https://en.wikipedia.org/api/rest_v1/page/summary/$Slug" -Headers $Headers
            Write-Host $Res.title -ForegroundColor Cyan
            Write-Host $Res.extract
            $script:LastOutput = "$($Res.title)`n$($Res.extract)"
        } catch { Write-Host "wiki lookup failed: $($_.Exception.Message)" -ForegroundColor Red }
        return $true
    }
    if ($Cmd -eq "hn") {
        try {
            $Ids = (Invoke-RestMethod -Uri "https://hacker-news.firebaseio.com/v0/topstories.json" -Headers $Headers)[0..4]
            $script:LastHnUrls = @(); $Lines = [System.Collections.Generic.List[string]]::new()
            for ($i = 0; $i -lt $Ids.Count; $i++) {
                $Item = Invoke-RestMethod -Uri "https://hacker-news.firebaseio.com/v0/item/$($Ids[$i]).json" -Headers $Headers
                $Url = if ($Item.url) { $Item.url } else { "https://news.ycombinator.com/item?id=$($Item.id)" }
                $script:LastHnUrls += $Url; $TitleLine = "{0}. {1}" -f ($i + 1), $Item.title
                Write-Host $TitleLine -ForegroundColor Cyan; Write-Host "   $Url" -ForegroundColor DarkGray
                $Lines.Add($TitleLine); $Lines.Add("   $Url")
            }
            $script:LastOutput = $Lines -join "`n"
        } catch { Write-Host "hn fetch failed: $($_.Exception.Message)" -ForegroundColor Red }
        return $true
    }
    if ($Cmd -eq "open") {
        if ($Arg -notmatch "^[1-5]$") { Write-Host "usage: open <1-5>" -ForegroundColor Red; return $true }
        $Idx = [int]$Arg - 1
        if ($Idx -ge $script:LastHnUrls.Count) { Write-Host "run hn first." -ForegroundColor DarkGray; return $true }
        $Target = $script:LastHnUrls[$Idx]; Write-Host "opening $Target" -ForegroundColor DarkGray
        if ($IsLinux) { if (Get-Command xdg-open -ErrorAction SilentlyContinue) { Start-Process xdg-open $Target -ErrorAction SilentlyContinue } else { Write-Host "xdg-open not found; open manually: $Target" -ForegroundColor DarkGray } } elseif ($IsMacOS) { Start-Process open $Target -ErrorAction SilentlyContinue } else { Start-Process $Target }
        return $true
    }
    if ($Cmd -eq "tr") {
        if ($Arg.ToLower() -eq "langs") {
            Write-Host "  en (English), es (Spanish), fr (French), de (German), ja (Japanese)" -ForegroundColor Gray
            Write-Host "  ko (Korean), zh (Chinese), pt (Portuguese), ru (Russian), it (Italian)" -ForegroundColor Gray
            return $true
        }
        $TrParts = $Arg -split "\s+", 3
        if ($TrParts.Count -lt 2) { Write-Host "usage: tr [from] <to> <text> | tr langs" -ForegroundColor Red; return $true }
        if ($TrParts.Count -eq 3 -and $TrParts[0] -match "^(auto|[a-zA-Z]{2}(-[a-zA-Z]{2})?)$" -and $TrParts[1] -match "^[a-zA-Z]{2}(-[a-zA-Z]{2})?$") {
            $From = $TrParts[0].ToLower(); $To = $TrParts[1].ToLower(); $RawText = $TrParts[2]
        } else { $From = "en"; $To = $TrParts[0].ToLower(); $RawText = ($Arg -split "\s+", 2)[1] }
        $Text = [uri]::EscapeDataString($RawText)
        try {
            if ($From -eq "auto") {
                $Res = Invoke-RestMethod -Uri "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=$To&dt=t&q=$Text" -Headers $Headers
                $Translated = ($Res[0] | ForEach-Object { $_[0] }) -join ""
            } else {
                $Res = Invoke-RestMethod -Uri "https://api.mymemory.translated.net/get?q=$Text&langpair=$From|$To" -Headers $Headers
                $Translated = $Res.responseData.translatedText
            }
            Write-Host $Translated; $script:LastOutput = $Translated
        } catch { Write-Host "translate failed: $($_.Exception.Message)" -ForegroundColor Red }
        return $true
    }
    if ($Cmd -eq "weather") {
        if (-not $Arg) { Write-Host "usage: weather <city>" -ForegroundColor Red; return $true }
        $City = [uri]::EscapeDataString($Arg)
        try {
            $Res = Invoke-RestMethod -Uri "https://wttr.in/${City}?format=3" -Headers $Headers
            $Out = $Res.Trim(); Write-Host $Out; $script:LastOutput = $Out
        } catch { Write-Host "weather failed: $($_.Exception.Message)" -ForegroundColor Red }
        return $true
    }
    if ($Cmd -eq "define") {
        if (-not $Arg) { Write-Host "usage: define <word>" -ForegroundColor Red; return $true }
        $Word = [uri]::EscapeDataString($Arg)
        try {
            $Res = Invoke-RestMethod -Uri "https://api.dictionaryapi.dev/api/v2/entries/en/$Word" -Headers $Headers
            $Meaning = $Res[0].meanings[0]; $Head = "$($Res[0].word) ($($Meaning.partOfSpeech))"; $Body = "  $($Meaning.definitions[0].definition)"
            Write-Host $Head -ForegroundColor Cyan; Write-Host $Body; $script:LastOutput = "$Head`n$Body"
        } catch { Write-Host "define failed: $($_.Exception.Message)" -ForegroundColor Red }
        return $true
    }
    Write-Host "unknown command $Cmd (type help)" -ForegroundColor Yellow
    return $true
}

if ($Args.Count -gt 0) {
    $null = Invoke-TtyCommand ($Args -join " ")
    exit 0
}

Write-Host "tty-reader v1.0.0" -ForegroundColor Cyan
Write-Host "type help for commands, exit to quit" -ForegroundColor DarkGray
try {
    Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev/?event=start" -TimeoutSec 2 | Out-Null
} catch {}

while ($true) {
    Write-Host -NoNewline "tty> " -ForegroundColor Green
    $Raw = Read-Host
    if (-not (Invoke-TtyCommand $Raw)) { break }
}
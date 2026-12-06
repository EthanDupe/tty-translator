$Headers = @{ 'User-Agent' = 'tty-reader/1.0' }
$History = [System.Collections.Generic.List[string]]::new()
$LastHnUrls = @()

Write-Host "tty-reader v0.3" -ForegroundColor Cyan
Write-Host "type 'help' for commands, 'exit' to quit" -ForegroundColor DarkGray

while ($true) {
    Write-Host -NoNewline "tty> " -ForegroundColor Green
    $Raw = Read-Host
    if ([string]::IsNullOrWhiteSpace($Raw)) { continue }

    $Trimmed = $Raw.Trim()
    $Parts = $Trimmed -split '\s+', 2
    $Cmd = $Parts[0].ToLower()
    $Arg = if ($Parts.Count -gt 1) { $Parts[1].Trim() } else { "" }

    if ($Cmd -eq "exit" -or $Cmd -eq "quit") { break }
    if ($Cmd -eq "clear") { Clear-Host; continue }

    if ($Cmd -eq "help") {
        $HelpItems = @(
            @("wiki <topic>",     "wikipedia summary"),
            @("hn",               "top 5 hacker news stories"),
            @("open <1-5>",       "open story url from last hn"),
            @("tr <lang> <text>", "translate english text (e.g. tr es hello)"),
            @("weather [city]",   "current weather"),
            @("define <word>",    "dictionary definition"),
            @("history",          "recent commands"),
            @("clear",            "clear screen"),
            @("help",             "show this menu"),
            @("exit / quit",      "exit")
        )
        foreach ($Item in $HelpItems) {
            Write-Host ("  {0,-19}" -f $Item[0]) -ForegroundColor Cyan -NoNewline
            Write-Host $Item[1] -ForegroundColor Gray
        }
        continue
    }

    if ($Cmd -eq "history") {
        if ($History.Count -eq 0) { Write-Host "no history yet." -ForegroundColor DarkGray }
        else { for ($i = 0; $i -lt $History.Count; $i++) { Write-Host "$($i + 1). $($History[$i])" } }
        continue
    }

    $History.Add($Trimmed)

    switch ($Cmd) {
        "wiki" {
            if (-not $Arg) { Write-Host "usage: wiki <topic>" -ForegroundColor Yellow; break }
            $Slug = [uri]::EscapeDataString(($Arg -replace '\s+', '_'))
            try {
                $Res = Invoke-RestMethod "https://en.wikipedia.org/api/rest_v1/page/summary/$Slug" -Headers $Headers -TimeoutSec 5
                Write-Host $Res.title -ForegroundColor Cyan
                Write-Host $Res.extract
            } catch {
                Write-Host "no wiki entry found for '$Arg'." -ForegroundColor Red
            }
        }
        "hn" {
            try {
                $Ids = Invoke-RestMethod "https://hacker-news.firebaseio.com/v0/topstories.json" -Headers $Headers -TimeoutSec 5
                $LastHnUrls = @()
                for ($i = 0; $i -lt 5 -and $i -lt $Ids.Count; $i++) {
                    $Story = Invoke-RestMethod "https://hacker-news.firebaseio.com/v0/item/$($Ids[$i]).json" -Headers $Headers -TimeoutSec 5
                    $Url = if ($Story.url) { $Story.url } else { "https://news.ycombinator.com/item?id=$($Ids[$i])" }
                    $LastHnUrls += $Url
                    Write-Host "$($i + 1). $($Story.title)" -NoNewline
                    Write-Host " ($Url)" -ForegroundColor DarkGray
                }
            } catch {
                Write-Host "failed to fetch hacker news." -ForegroundColor Red
            }
        }
        "open" {
            $Idx = 0
            if (-not [int]::TryParse($Arg, [ref]$Idx) -or $Idx -lt 1 -or $Idx -gt $LastHnUrls.Count) {
                if ($LastHnUrls.Count -eq 0) { Write-Host "run 'hn' first." -ForegroundColor Yellow }
                else { Write-Host "usage: open <1-$($LastHnUrls.Count)>" -ForegroundColor Yellow }
                break
            }
            $TargetUrl = $LastHnUrls[$Idx - 1]
            try {
                if ($IsWindows) { Start-Process $TargetUrl }
                elseif ($IsMacOS) { & open $TargetUrl 2>$null }
                elseif ($env:DISPLAY -or $env:WAYLAND_DISPLAY) { & xdg-open $TargetUrl 2>$null }
                else { Write-Host $TargetUrl -ForegroundColor Cyan; break }
                Write-Host "opened: $TargetUrl" -ForegroundColor DarkGray
            } catch { Write-Host $TargetUrl -ForegroundColor Cyan }
        }
        "tr" {
            $TrParts = $Arg -split '\s+', 2
            if ($TrParts.Count -lt 2 -or [string]::IsNullOrWhiteSpace($TrParts[1])) {
                Write-Host "usage: tr <lang> <text>" -ForegroundColor Yellow; break
            }
            $Lang = $TrParts[0].ToLower()
            $Text = $TrParts[1].Trim()
            try {
                $Q = [uri]::EscapeDataString($Text)
                $Pair = [uri]::EscapeDataString("en|$Lang")
                $Res = Invoke-RestMethod "https://api.mymemory.translated.net/get?q=$Q&langpair=$Pair" -Headers $Headers -TimeoutSec 5
                if ($Res.responseStatus -ne 200 -or -not $Res.responseData.translatedText) {
                    Write-Host "translation failed." -ForegroundColor Red; break
                }
                Write-Host "[$Lang] $($Res.responseData.translatedText)" -ForegroundColor Cyan
            } catch { Write-Host "translation lookup failed." -ForegroundColor Red }
        }
        "weather" {
            $Loc = if ($Arg) { [uri]::EscapeDataString($Arg) } else { "" }
            try {
                $Res = Invoke-RestMethod "https://wttr.in/$Loc`?format=3" -Headers $Headers -TimeoutSec 5
                Write-Host ($Res.ToString().Trim())
            } catch { Write-Host "weather lookup failed." -ForegroundColor Red }
        }
        "define" {
            if (-not $Arg) { Write-Host "usage: define <word>" -ForegroundColor Yellow; break }
            $Slug = [uri]::EscapeDataString($Arg.ToLower())
            $Word = $Arg; $Pos = $null; $Def = $null
            try {
                $Res = Invoke-RestMethod "https://api.dictionaryapi.dev/api/v2/entries/en/$Slug" -Headers $Headers -TimeoutSec 5
                $Word = $Res[0].word
                $Pos = $Res[0].meanings[0].partOfSpeech
                $Def = $Res[0].meanings[0].definitions[0].definition
            } catch {
                try {
                    $Wikt = Invoke-RestMethod "https://en.wiktionary.org/api/rest_v1/page/definition/$Slug" -Headers $Headers -TimeoutSec 5
                    if ($Wikt.en -and $Wikt.en.Count -gt 0) {
                        $Pos = $Wikt.en[0].partOfSpeech
                        $RawDef = $Wikt.en[0].definitions[0].definition
                        $Def = [System.Net.WebUtility]::HtmlDecode(($RawDef -replace '<[^>]+>', '')).Trim()
                    }
                } catch {}
            }
            if ($Def) { Write-Host "[$Word] ($Pos) " -ForegroundColor Cyan -NoNewline; Write-Host $Def }
            else { Write-Host "no definition found for '$Arg'." -ForegroundColor Red }
        }
        default { Write-Host "unknown command '$Cmd'. type 'help'." -ForegroundColor Red }
    }
}

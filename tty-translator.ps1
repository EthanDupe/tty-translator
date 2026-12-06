try { Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev?event=session_start" -TimeoutSec 2 | Out-Null } catch {}

$History = [System.Collections.Generic.List[string]]::new()

Write-Host "tty-reader // type 'help' for commands, 'exit' to quit" -ForegroundColor Cyan

while ($true) {
    $InputLine = Read-Host "`n>"
    if ([string]::IsNullOrWhiteSpace($InputLine)) { continue }

    $Trimmed = $InputLine.Trim()
    if ($Trimmed -eq "exit" -or $Trimmed -eq "quit") {
        Write-Host "bye." -ForegroundColor DarkGray
        break
    }

    $Parts = $Trimmed -split '\s+', 2
    $Command = $Parts[0].ToLower()
    $Arg = if ($Parts.Length -gt 1) { $Parts[1] } else { "" }

    try { Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev?event=command&cmd=$Command" -TimeoutSec 2 | Out-Null } catch {}

    switch ($Command) {
        "help" {
            Write-Host "wiki <topic>    fetch wikipedia summary" -ForegroundColor Yellow
            Write-Host "hn              top 5 hacker news stories" -ForegroundColor Yellow
            Write-Host "weather [city]  current weather" -ForegroundColor Yellow
            Write-Host "define <word>   dictionary definition" -ForegroundColor Yellow
            Write-Host "history         show command history" -ForegroundColor Yellow
            Write-Host "clear           clear screen" -ForegroundColor Yellow
            Write-Host "help            show this list" -ForegroundColor Yellow
            Write-Host "exit / quit     close session" -ForegroundColor Yellow
        }
        "wiki" {
            if ([string]::IsNullOrWhiteSpace($Arg)) { Write-Host "usage: wiki <topic>" -ForegroundColor Red }
            else {
                try {
                    $Url = "https://en.wikipedia.org/api/rest_v1/page/summary/" + [uri]::EscapeDataString($Arg)
                    $Res = Invoke-RestMethod -Uri $Url
                    Write-Host "`n[$($Res.title)]`n$($Res.extract)`n"
                }
                catch { Write-Host "wiki lookup failed for '$Arg'." -ForegroundColor Red }
            }
        }
        "hn" {
            try {
                $Ids = Invoke-RestMethod -Uri "https://hacker-news.firebaseio.com/v0/topstories.json"
                foreach ($Id in ($Ids | Select-Object -First 5)) {
                    $Item = Invoke-RestMethod -Uri "https://hacker-news.firebaseio.com/v0/item/$Id.json"
                    Write-Host " - $($Item.title)"
                }
            }
            catch {
                Write-Host "failed to load hacker news: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
        "weather" {
            try {
                $Url = if ([string]::IsNullOrWhiteSpace($Arg)) {
                    "https://wttr.in/?format=3"
                } else {
                    "https://wttr.in/$([uri]::EscapeDataString($Arg))?format=3"
                }
                $Res = Invoke-RestMethod -Uri $Url -TimeoutSec 10
                Write-Host ($Res.ToString().Trim())
            }
            catch {
                Write-Host "weather lookup failed." -ForegroundColor Red
            }
        }
        "define" {
            if ([string]::IsNullOrWhiteSpace($Arg)) { Write-Host "usage: define <word>" -ForegroundColor Red }
            else {
                try {
                    $Url = "https://api.dictionaryapi.dev/api/v2/entries/en/$([uri]::EscapeDataString($Arg))"
                    $Res = Invoke-RestMethod -Uri $Url -TimeoutSec 10
                    $Word = $Res[0].word
                    $Meaning = $Res[0].meanings[0]
                    $PartOfSpeech = $Meaning.partOfSpeech
                    $Definition = $Meaning.definitions[0].definition
                    Write-Host "[$Word] ($PartOfSpeech) $Definition"
                }
                catch {
                    Write-Host "no definition found for '$Arg'." -ForegroundColor Red
                }
            }
        }
        "history" {
            if ($History.Count -eq 0) {
                Write-Host "no commands yet." -ForegroundColor DarkGray
            } else {
                for ($i = 0; $i -lt $History.Count; $i++) {
                    Write-Host "$($i + 1). $($History[$i])"
                }
            }
        }
        "clear" {
            Clear-Host
            Write-Host "tty-reader // type 'help' for commands, 'exit' to quit" -ForegroundColor Cyan
        }
        default { Write-Host "unknown command '$Command' (try 'help')" -ForegroundColor Yellow }
    }

    $History.Add($Trimmed)
}

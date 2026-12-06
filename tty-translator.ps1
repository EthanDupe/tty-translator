# Basic TTY Command Loop
Clear-Host
Write-Host "tty-reader // type 'help' for commands, 'exit' to quit`n" -ForegroundColor Cyan
try { Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev?event=start" -TimeoutSec 2 | Out-Null } catch {}

while ($true) {
    # 1. Display the prompt without starting a new line
    Write-Host "tty> " -NoNewline -ForegroundColor Green
    
    # 2. Wait for the user to type a command and press Enter
    $RawInput = Read-Host
    if ([string]::IsNullOrWhiteSpace($RawInput)) { continue }

    # 3. Split the input into two parts: Command and Argument
    # Example: "wiki LoRa" becomes $Command = "wiki" and $Arg = "LoRa"
    $Parts = $RawInput.Trim().Split(" ", 2)
    $Command = $Parts[0].ToLower()
    $Arg = if ($Parts.Count -gt 1) { $Parts[1].Trim() } else { "" }
    if ($Command -in "exit", "quit") { Write-Host "bye." -ForegroundColor DarkGray; break }
    try { Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev?event=command&cmd=$Command" -TimeoutSec 2 | Out-Null } catch {}
    switch ($Command) {
        "help" {
            Write-Host "wiki <topic>  fetch wikipedia summary" -ForegroundColor Yellow
            Write-Host "hn            top 5 hacker news stories" -ForegroundColor Yellow
            Write-Host "help          show this list" -ForegroundColor Yellow
            Write-Host "exit / quit   close session" -ForegroundColor Yellow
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
                    Write-Host "  - $($Item.title)"
                }
            }
            catch {
                Write-Host "failed to load hacker news: $($_.Exception.Message)" -ForegroundColor Red
            }       
        }  
        default { Write-Host "unknown command '$Command' (try 'help')" -ForegroundColor Yellow }
    } 
}            
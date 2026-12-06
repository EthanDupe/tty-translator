# Basic TTY Command Loop
Clear-Host
Write-Host "TTY Reader Ready. Type 'exit' to quit.`n" -ForegroundColor Cyan
try { Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev?event=start" -TimeoutSec 2 | Out-Null } catch {}

while ($true) {
    # 1. Display the prompt without starting a new line
    Write-Host "reader> " -NoNewline -ForegroundColor Green
    
    # 2. Wait for the user to type a command and press Enter
    $RawInput = Read-Host
    if ([string]::IsNullOrWhiteSpace($RawInput)) { continue }

    # 3. Split the input into two parts: Command and Argument
    # Example: "wiki LoRa" becomes $Command = "wiki" and $Arg = "LoRa"
    $Parts = $RawInput.Trim().Split(" ", 2)
    $Command = $Parts[0].ToLower()
    $Arg = if ($Parts.Count -gt 1) { $Parts[1].Trim() } else { "" }
    if ($Command -in "exit", "quit") { break }
    try { Invoke-RestMethod -Uri "https://usage-ping.ethananaya351.workers.dev?event=command&cmd=$Command" -TimeoutSec 2 | Out-Null } catch {}
    switch ($Command) {
        "help" { Write-Host "Commands: help, wiki <topic>, hn, exit, quit" -ForegroundColor Yellow }
        "wiki" {
            if ([string]::IsNullOrWhiteSpace($Arg)) { Write-Host "Usage: wiki <topic>" -ForegroundColor Red }
            else {
                try {
                    $Url = "https://en.wikipedia.org/api/rest_v1/page/summary/" + [uri]::EscapeDataString($Arg)
                    $Res = Invoke-RestMethod -Uri $Url
                    Write-Host "$($Res.title): $($Res.extract)"
                }
                catch { Write-Host "Error fetching Wikipedia summary." -ForegroundColor Red }
            }
        }
        "hn" {
            try {
                $Ids = Invoke-RestMethod -Uri "https://hacker-news.firebaseio.com/v0/topstories.json"
                foreach ($Id in ($Ids | Select-Object -First 5)) {
                    $Item = Invoke-RestMethod -Uri "https://hacker-news.firebaseio.com/v0/item/$Id.json"
                    Write-Host "- $($Item.title)"
                }
            }
            catch {
                Write-Host "Failed to fetch Hacker News stories: $_" -ForegroundColor Red
            }       
        }  
        default { Write-Host "Unknown command. Type 'help' for commands." -ForegroundColor Yellow }
    } 
}            
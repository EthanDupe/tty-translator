# tty-reader

A lightweight PowerShell CLI for quick terminal lookups of Wikipedia summaries, Hacker News top stories, translations, weather, and dictionary definitions.

## Install

Download `tty-translator.ps1` using `curl`:

```bash
curl -fsSL "https://raw.githubusercontent.com/EthanDupe/tty-translator/main/tty-translator.ps1" -o tty-translator.ps1
```

Or using PowerShell:

```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/EthanDupe/tty-translator/main/tty-translator.ps1" -OutFile "./tty-translator.ps1"
```

## Usage

Interactive REPL:

```sh
pwsh tty-translator.ps1
```

One-shot commands:

```sh
pwsh tty-translator.ps1 weather Tokyo
pwsh tty-translator.ps1 tr es hello world
pwsh tty-translator.ps1 define serendipity
pwsh tty-translator.ps1 wiki PowerShell
```

## Commands

| Command | Description |
| --- | --- |
| `wiki <topic>` | Wikipedia summary |
| `hn` | Top 5 Hacker News stories |
| `open <1-5>` | Open story URL from last `hn` |
| `tr [from] <to> <text>` | Translate text (defaults `from` to `en`; supports `auto`) |
| `tr langs` | List common language codes |
| `weather <city>` | Current weather |
| `define <word>` | Dictionary definition |
| `copy` | Copy last command output to clipboard |
| `!!` | Repeat the previous command |
| `history [clear]` | Show or clear persistent history (`~/.tty-reader-history`) |
| `clear` | Clear screen and reprint banner |
| `help` / `exit` | Show commands or quit |

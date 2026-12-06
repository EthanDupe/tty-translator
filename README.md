# tty-reader

A lightweight PowerShell CLI for quick terminal lookups—Wikipedia summaries, Hacker News top stories, translations, weather, and dictionary definitions.

## Usage

Interactive REPL:
```sh
pwsh tty-translator.ps1
```

One-shot command:
```sh
pwsh tty-translator.ps1 weather Tokyo
pwsh tty-translator.ps1 tr es hello world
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
| `clear` / `exit` | Clear screen / quit |

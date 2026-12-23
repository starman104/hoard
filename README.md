# hoard

Download YouTube videos (pick the quality, or just the audio as mp3) and Instagram reels, photo posts, carousels and
private stories - from one command. Paste a link, that's it.

## Install

**macOS / Linux**
```sh
curl -fsSL https://raw.githubusercontent.com/YOUR_GITHUB_USERNAME/hoard/main/install.sh | sh
```

**Windows (PowerShell)**
```powershell
irm https://raw.githubusercontent.com/YOUR_GITHUB_USERNAME/hoard/main/install.ps1 | iex
```

Open a **new** terminal afterwards - `hoard` then works from any folder. The installer needs Python 3.10+ and puts
everything in a private environment (`~/.local/share/hoard`, or `%LOCALAPPDATA%\hoard` on Windows); it never touches
your system Python.

## Use

**Always put the link in quotes** (`'...'`). Without them zsh and other shells choke on `?` and `&` in links
(`zsh: no matches found`).

```sh
hoard 'https://youtu.be/abc123'            # choose quality by number
hoard 'https://youtu.be/abc123' --audio    # mp3 + bitrate choice (YouTube only)
hoard 'https://www.instagram.com/reel/...' # best quality, no questions
hoard 'https://www.instagram.com/p/...'    # photo/carousel: pick which items
hoard                                      # no link? uses the one on your clipboard
```

A folder picker asks where to save (it remembers the last one).

| Command | What it does |
|---|---|
| `hoard --login` | Opens a private login window for Instagram (private stories, friends' posts). Only the Instagram cookies are stored, locally, readable only by you. `--login --paste` if no window is available. |
| `hoard --logout` | Deletes the saved login |
| `hoard --raw [FILE]` | Download from a JSON response copied out of the browser's Network tab |
| `hoard --update` | Update yt-dlp & friends (fixes most YouTube breakage) |
| `hoard --self-update` | Update hoard itself from this repo |
| `hoard --doctor` | Check what's installed and what's missing |
| `hoard --setup-shell` | Optional, zsh only: lets you skip the quotes. Links with `&` still need them. |

Instagram videos are automatically converted to H.264/AAC when needed, so they play in QuickTime, not just browsers.

## Platform notes

- **macOS**: Finder folder picker, built-in WebKit login window.
- **Windows**: Explorer folder picker; login window needs the Edge WebView2 runtime (already on Windows 10/11).
- **Linux**: folder picker via `zenity`/`kdialog`/tkinter, else you type the path; `--login` uses paste mode unless
  you `pip install pywebview[qt]` into hoard's environment. Clipboard needs `wl-paste`, `xclip` or `xsel`.
- Uninstall: `curl -fsSL .../install.sh | sh -s -- --uninstall` (Windows: run `install.ps1` with `-Uninstall`).

Only download what you have the right to. Respect the platforms' terms and creators' rights.

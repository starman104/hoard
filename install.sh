#!/bin/sh
# hoard installer for macOS and Linux.
#   curl -fsSL https://raw.githubusercontent.com/starman104/hoard/main/install.sh | sh
# Uninstall:  curl -fsSL .../install.sh | sh -s -- --uninstall
set -eu

REPO="${HOARD_REPO:-starman104/hoard}"
BRANCH="${HOARD_BRANCH:-main}"
RAW="https://raw.githubusercontent.com/$REPO/$BRANCH"
BIN="$HOME/.local/bin"
APP="$HOME/.local/share/hoard"
OS="$(uname -s)"

say() { printf '%s\n' "$*"; }
die() { printf 'hoard installer: %s\n' "$*" >&2; exit 1; }

if [ "${1:-}" = "--uninstall" ]; then
  rm -rf "$APP" "$BIN/hoard"
  say "hoard removed. (Saved login + last folder, if any, are in ~/.config/hoard - run 'hoard --logout' first, or delete that folder.)"
  say "You can delete the 'added by hoard' lines in your shell rc files if you like."
  exit 0
fi

# ---- 1. a Python that current yt-dlp supports (3.10+)
PY=""
for c in python3.14 python3.13 python3.12 python3.11 python3.10 python3 \
         /opt/homebrew/bin/python3 /usr/local/bin/python3; do
  p="$(command -v "$c" 2>/dev/null || true)"
  [ -n "$p" ] || continue
  if "$p" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' 2>/dev/null; then PY="$p"; break; fi
done
if [ -z "$PY" ]; then
  if [ "$OS" = "Darwin" ]; then HINT="brew install python    (Homebrew: https://brew.sh)"
  else HINT="sudo apt install python3 python3-venv    (or your distro's package manager)"; fi
  die "need Python 3.10 or newer (Apple's built-in 3.9 is too old). Install it with:
    $HINT
then run this installer again."
fi
say "Using $("$PY" -V) at $PY"

# ---- 2. private environment (keeps hoard's packages away from your system Python)
mkdir -p "$APP" "$BIN"
if [ ! -x "$APP/venv/bin/python" ]; then
  "$PY" -m venv "$APP/venv" 2>/dev/null || die "couldn't create a virtual environment.
On Debian/Ubuntu run:  sudo apt install python3-venv   then run this again."
fi
VPY="$APP/venv/bin/python"
say "Installing yt-dlp, gallery-dl and ffmpeg helper (a minute or so)..."
"$VPY" -m pip install -q --upgrade pip >/dev/null 2>&1 || true
"$VPY" -m pip install -q --upgrade yt-dlp gallery-dl imageio-ffmpeg yt-dlp-ejs \
  || die "pip couldn't install the packages - the message above says why."
if [ "$OS" = "Darwin" ]; then   # login window (macOS's built-in WebKit). Linux: --login falls back to paste mode.
  "$VPY" -m pip install -q --upgrade pywebview >/dev/null 2>&1 || say "  (skipped the login-window helper; 'hoard --login --paste' still works)"
fi

# ---- 3. hoard itself
TMP="$APP/hoard.py.new"
if [ -n "${HOARD_SRC:-}" ]; then cp "$HOARD_SRC" "$TMP"        # local copy (for testing)
else curl -fsSL "$RAW/hoard" -o "$TMP" || die "couldn't download $RAW/hoard (is the repo public?)"; fi
head -c 2 "$TMP" | grep -q '#!' || die "downloaded file doesn't look like hoard"
sed "s|starman104/hoard|$REPO|g" "$TMP" > "$APP/hoard.py"; rm -f "$TMP"
chmod 755 "$APP/hoard.py"
cat > "$BIN/hoard" <<LAUNCH
#!/bin/sh
exec "$VPY" "$APP/hoard.py" "\$@"
LAUNCH
chmod 755 "$BIN/hoard"

# ---- 4. make 'hoard' work from any folder (add ~/.local/bin to PATH, once)
LINE='export PATH="$HOME/.local/bin:$PATH"  # added by hoard'
add_line() { [ -f "$1" ] && grep -q 'added by hoard' "$1" && return 0; printf '\n%s\n' "$LINE" >> "$1"; say "  added hoard to PATH in $1"; }
case ":$PATH:" in *":$BIN:"*) ONPATH=1 ;; *) ONPATH=0 ;; esac
SH="$(basename "${SHELL:-sh}")"
if [ "$ONPATH" = 0 ] || [ "${HOARD_FORCE_PATH:-0}" = 1 ]; then
  case "$SH" in
    zsh)  add_line "${ZDOTDIR:-$HOME}/.zshrc" ;;
    bash) if [ "$OS" = "Darwin" ]; then add_line "$HOME/.bash_profile"; else add_line "$HOME/.bashrc"; fi ;;
    fish) command -v fish >/dev/null 2>&1 && fish -c "fish_add_path $BIN" 2>/dev/null && say "  added hoard to PATH for fish" ;;
    *)    add_line "$HOME/.profile" ;;
  esac
fi
"$BIN/hoard" --setup-shell >/dev/null 2>&1 || true   # zsh: lets you paste links without quotes

say ""
say "hoard is installed."
say "Open a NEW terminal tab/window (or run:  exec \$SHELL -l ) and then, from any folder:"
say "    hoard https://youtu.be/...        hoard --help        hoard --doctor"

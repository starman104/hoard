#!/bin/sh
# One-time: create the GitHub repo and push everything.  Needs the GitHub CLI:  brew install gh && gh auth login
set -eu
command -v gh >/dev/null 2>&1 || { echo "Install the GitHub CLI first:  brew install gh   then   gh auth login"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "Run:  gh auth login"; exit 1; }
cd "$(dirname "$0")"
USER_NAME="$(gh api user -q .login)"
REPO="$USER_NAME/hoard"
for f in hoard install.sh install.ps1 README.md; do
  sed "s|YOUR_GITHUB_USERNAME/hoard|$REPO|g" "$f" > "$f.tmp" && cat "$f.tmp" > "$f" && rm "$f.tmp"
done
[ -d .git ] || git init -q -b main
git add hoard install.sh install.ps1 README.md publish.sh
git -c user.name="$USER_NAME" -c user.email="${USER_NAME}@users.noreply.github.com" commit -q -m "hoard: initial release" || true
if gh repo view "$REPO" >/dev/null 2>&1; then
  git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$REPO.git"
  git push -u origin main
else
  gh repo create "$REPO" --public --source=. --remote=origin --push \
    --description "Download YouTube videos/audio and Instagram posts, reels and private stories from the terminal"
fi
echo
echo "Published: https://github.com/$REPO"
echo "Install anywhere:"
echo "  macOS/Linux:  curl -fsSL https://raw.githubusercontent.com/$REPO/main/install.sh | sh"
echo "  Windows:      irm https://raw.githubusercontent.com/$REPO/main/install.ps1 | iex"

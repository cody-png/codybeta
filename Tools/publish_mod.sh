#!/usr/bin/env bash
# KIF: publish a mod to the community catalog (cody-png/kif-discord-mods)
# through your own GitHub account and the GitHub CLI (gh).
# Options > Mods > Publish a mod starts this; you can run it yourself too:
#
#   bash publish_mod.sh <mod folder> <catalog folder name> <branch> <commit message file> <pull request body file> <mod id>
#
# Catalog contributors (write access) publish straight to main: only their
# own mod's folder. A folder's owners are the logins on its line in the
# catalog's owners.txt ("folder: login login", changed only by a reviewed
# commit); with no line, the account that added the folder or last changed it.
# Everyone else (and a contributor who isn't the owner) gets a pull request
# from their fork, reviewed before it goes live.
# The message file's first line is the commit's and pull request's title.
# KIF never sees your GitHub sign-in: gh keeps it.
#   KIF_PUBLISH_DRY=1     stop before anything is pushed (shows what would happen)
#   KIF_PUBLISH_CACHE     where the copy of the catalog is kept
#   KIF_PUBLISH_GITHUB    GitHub's address for git (only changed for testing)
set -u

MODDIR="${1:-}"; FOLDER="${2:-}"; BRANCH="${3:-}"; MSGFILE="${4:-}"; BODYFILE="${5:-}"; ID="${6:-}"
UPSTREAM="cody-png/kif-discord-mods"
GITHUB="${KIF_PUBLISH_GITHUB:-https://github.com}"
CACHE="${KIF_PUBLISH_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/kif/publish/kif-discord-mods}"

finish() {
  echo
  [ -n "${KIF_PUBLISH_NO_PAUSE:-}" ] || read -r -p "Press Enter to close this window." _ || true
  exit "$1"
}
fail() {
  echo
  echo "Stopped: $1"
  echo "Nothing was published unless a link was shown above."
  finish 1
}

# a failed git command worth trying again: no connection (not a refused push or a sign-in problem)
net_error() {
  case "$1" in
    *"Could not resolve host"*|*"Failed to connect"*|*"Could not connect"*|*"timed out"*|*"Connection reset"*|*"RPC failed"*|*"hung up"*|*"early EOF"*|*"Empty reply"*|*"SSL_ERROR"*) return 0 ;;
  esac
  return 1
}
# a new fork isn't ready for a moment: "not found" is worth a wait too
wait_error() {
  net_error "$1" && return 0
  case "$1" in *"not found"*|*"Not Found"*) return 0 ;; esac
  return 1
}
lc() { printf '%s' "$1" | tr 'A-Z' 'a-z'; }
same() { [ -n "$1" ] && [ "$(lc "$1")" = "$(lc "$2")" ]; }
use_fork() {
  echo "Making your own copy (fork) of $UPSTREAM, if you don't have one yet..."
  gh repo fork "$UPSTREAM" --clone=false >/dev/null 2>&1 || fail "couldn't fork $UPSTREAM."
  # shortcut: assumes the fork kept the name kif-discord-mods; a renamed fork needs KIF_PUBLISH_CACHE pointed at a clone of it
  TARGET="$LOGIN/kif-discord-mods"
}
# the GitHub account behind a commit; else yours, when the commit has your address
author_of() {
  [ -n "$1" ] || return 0
  local a e
  a="$(gh api "repos/$UPSTREAM/commits/$1" --jq .author.login 2>/dev/null)"
  [ "$a" = "null" ] && a=""
  if [ -z "$a" ]; then
    e="$(lc "$(git log -1 --format=%ae "$1")")"
    { [ "$e" = "$(lc "$EMAIL")" ] || [ "$e" = "$(lc "$LOGIN")@users.noreply.github.com" ]; } && a="$LOGIN"
  fi
  printf '%s' "$a"
}
# the folder's line in owners.txt on the catalog's main, as "= login login ": empty when there is none
owners_entry() {
  git show upstream/main:owners.txt 2>/dev/null | tr -d '\r' | awk -v f="$(lc "$FOLDER")" '
    /^[ \t]*#/ { next }
    { i = index($0, ":"); if (i == 0) next
      k = substr($0, 1, i - 1); gsub(/^[ \t]+|[ \t]+$/, "", k)
      if (tolower(k) == f) { v = substr($0, i + 1); gsub(/[, \t]+/, " ", v); print "=" v " "; exit } }'
}

echo "Publish a KIF mod"
echo "================="
MODDIR="${MODDIR%/}"
[ -f "$MODDIR/mod.json" ] || fail "no mod.json in \"$MODDIR\". Start this from the game (Options > Mods > Publish a mod)."
[ -f "$MSGFILE" ] && [ -f "$BODYFILE" ] || fail "the message files from the game are missing. Start this from the game."
case "$FOLDER" in ""|*/*|*\\*|*..*|.*) fail "\"$FOLDER\" can't be a catalog folder name." ;; esac
case "$BRANCH" in mod/*) ;; *) fail "\"$BRANCH\" isn't a mod/ branch." ;; esac
[[ "$ID" =~ ^[a-z0-9][a-z0-9_-]*$ ]] || fail "\"$ID\" isn't a mod id (a-z, 0-9, _ and -)."

# 1. Git and the GitHub CLI
for tool in git gh; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo
    if [ "$tool" = git ]; then echo "Git isn't installed. Install it (for example: sudo apt install git) and run this again."
    else echo "The GitHub CLI (gh) isn't installed. Install it from https://cli.github.com and run this again."; fi
    if command -v brew >/dev/null 2>&1; then
      read -r -p "Install $tool now with Homebrew? [y/N] " yn
      case "$yn" in [yY]*) brew install "$tool" || fail "Homebrew couldn't install $tool." ;; *) finish 1 ;; esac
    else
      finish 1
    fi
  fi
done

# 2. Sign in (once; gh remembers it)
if ! gh auth status >/dev/null 2>&1; then
  echo
  echo "Sign in to GitHub: a code is shown here, then your browser opens. Enter the code there."
  gh auth login --web --hostname github.com --git-protocol https || fail "GitHub sign-in didn't finish."
fi
LOGIN="$(gh api user --jq .login)" || fail "couldn't read your GitHub user name."
UID_="$(gh api user --jq .id)" || fail "couldn't read your GitHub user name."
[ -n "$LOGIN" ] && [ -n "$UID_" ] || fail "couldn't read your GitHub user name."
# GitHub's private address for the account: commits count as yours, your own email stays private
EMAIL="$UID_+$LOGIN@users.noreply.github.com"
echo "Signed in as $LOGIN."

# 3. Contributors push to the catalog (step 5 may still send them to their fork); everyone else to their fork
if [ "$(gh api "repos/$UPSTREAM" --jq .permissions.push 2>/dev/null)" = "true" ]; then
  DIRECT=1; TARGET="$UPSTREAM"
  echo "You're a contributor to the catalog: your own mods are published straight away."
else
  DIRECT=0
  use_fork
fi

# 4. A copy of the catalog on this computer, on a new branch from the catalog's main
ORIGIN="$GITHUB/$TARGET.git"
if [ ! -d "$CACHE/.git" ]; then
  rm -rf "$CACHE"; mkdir -p "$CACHE"
  n=0
  until out="$(git -c core.autocrlf=false clone -q "$ORIGIN" "$CACHE" 2>&1)"; do
    n=$((n + 1))
    if [ $n -ge 4 ] || ! wait_error "$out"; then echo "$out"; fail "couldn't download $TARGET."; fi
    echo "Waiting for GitHub to finish your copy..."; sleep 5
  done
fi
cd "$CACHE" || fail "can't open $CACHE."
git remote set-url origin "$ORIGIN"
git remote remove upstream >/dev/null 2>&1
git remote add upstream "$GITHUB/$UPSTREAM.git"
# pushes sign in through gh, in this copy only (your git settings stay as they are)
git config --local --unset-all credential.helper
git config --local --add credential.helper ""
git config --local --add credential.helper "!gh auth git-credential"
git config --local core.quotepath off
# the mod's files go up byte for byte, as the game checked them
git config --local core.autocrlf false
git fetch -q upstream main || fail "couldn't read $UPSTREAM."
git checkout -q -f -B "$BRANCH" upstream/main || fail "couldn't make the branch $BRANCH."
git clean -q -fdx

# 5. Contributors change only their own mod. The owners are the logins on the
# folder's line in owners.txt (the catalog's maintainer sets it, so editing the
# mod on GitHub never changes it); with no line, the account that added the
# folder or last changed it. Anyone else goes the pull request way.
HAS="$(git ls-tree --name-only upstream/main -- "$FOLDER")"
[ -z "$HAS" ] || [ -n "$(git ls-tree -d --name-only upstream/main -- "$FOLDER")" ] \
  || fail "\"$FOLDER\" is a file in the catalog, not a mod folder."
if [ "$DIRECT" = 1 ]; then
  ENTRY="$(owners_entry)"
  if [ -n "$HAS" ] || [ -n "$ENTRY" ]; then
    MINE=""
    LAST_BY="$(author_of "$(git log -1 --format=%H upstream/main -- "$FOLDER")")"
    if [ -n "$ENTRY" ]; then
      case "$(lc "$ENTRY")" in *" $(lc "$LOGIN") "*) MINE=1 ;; esac
      NAMES="${ENTRY#=}"; NAMES="${NAMES# }"; NAMES="${NAMES% }"; NAMES="${NAMES// /, }"
      WHYNOT="owners.txt in the catalog lists who may publish $FOLDER straight away."
    else
      FIRST_BY="$(author_of "$(git log --diff-filter=A --format=%H upstream/main -- "$FOLDER" | tail -n 1)")"
      { same "$FIRST_BY" "$LOGIN" || same "$LAST_BY" "$LOGIN"; } && MINE=1
      NAMES="${FIRST_BY:-someone else}"
      WHYNOT="The catalog's owners.txt has no line for $FOLDER, so the account that added the folder counts as its owner."
    fi
    same "$LOGIN" "${UPSTREAM%%/*}" && MINE=1   # the catalog's own account (it can't fork its own repository, and it can push anywhere)
    if [ -z "$MINE" ]; then
      echo
      echo "This mod's owner on the catalog is ${NAMES:-nobody}; you are signed in as $LOGIN."
      echo "$WHYNOT"
      echo "To publish updates to it straight away, ask the catalog's maintainer to add you as an owner of $FOLDER in owners.txt."
      echo "For now it goes as a pull request, which is reviewed before it goes live."
      DIRECT=0
      use_fork
      ORIGIN="$GITHUB/$TARGET.git"
      git remote set-url origin "$ORIGIN"
    elif [ -n "$HAS" ] && ! same "$LAST_BY" "$LOGIN"; then
      echo
      echo "Note: the catalog's $FOLDER folder was last changed by ${LAST_BY:-someone else}, not you. Publishing replaces it with your files, so a change made on GitHub is lost unless your folder has it too. Check the list below."
    fi
  fi
fi
if [ "$DIRECT" = 1 ]; then
  # shortcut: a text search, so an "id" inside another mod's dependency list also stops it (the safe side); parse the JSON if that gets in the way
  OTHER="$(git grep -l -E "[^a-z0-9_]id.[[:space:]]*:[[:space:]]*.$ID[^a-z0-9_-]" upstream/main -- '*/mod.json' 2>/dev/null \
           | sed 's#^upstream/main:##; s#/mod\.json$##' | grep -vxF -- "$FOLDER" | head -n 1)"
  [ -z "$OTHER" ] || fail "the id $ID is already used by the catalog's $OTHER folder. Ask on the KIF Discord."
fi

# 6. The mod's files (not its .git folder or KIF's install lists)
rm -rf "./$FOLDER"
mkdir -p "./$FOLDER"
cp -R "$MODDIR/." "./$FOLDER/" || fail "couldn't copy the mod's files."
find "./$FOLDER" -name .git -prune -exec rm -rf {} +
find "./$FOLDER" \( -name .kif_installed -o -name .installed_assets \) -type f -exec rm -f {} +
git add -A -- "$FOLDER"
if git diff --cached --quiet; then
  echo; echo "Nothing to upload: the catalog already has exactly these files."; finish 0
fi
git -c user.name="$LOGIN" -c user.email="$EMAIL" commit -q --cleanup=verbatim -F "$MSGFILE" \
  || fail "couldn't save the change (git commit)."
OUTSIDE="$(git diff --name-only upstream/main HEAD | awk -v p="$FOLDER/" 'index($0, p) != 1' | head -n 1)"
[ -z "$OUTSIDE" ] || fail "the change would touch $OUTSIDE, outside the mod's folder."
echo "Files ready:"
git --no-pager show --stat --format= HEAD | tail -n 15

if [ "${KIF_PUBLISH_DRY:-}" = "1" ]; then
  echo
  if [ "$DIRECT" = 1 ]; then echo "Dry run: would publish $FOLDER straight to $UPSTREAM main."
  else echo "Dry run: would push $BRANCH to $TARGET and open a pull request to $UPSTREAM."; fi
  finish 0
fi

# 7a. Contributors: straight to main
if [ "$DIRECT" = 1 ]; then
  n=0
  until out="$(git push -q origin "HEAD:main" 2>&1)"; do
    n=$((n + 1))
    net_error "$out" || { echo "$out"; fail "couldn't publish: the catalog changed while this ran, or GitHub refused the upload. Run it again."; }
    [ $n -ge 3 ] && fail "couldn't publish: no connection to GitHub. Run it again."
    echo "Upload failed, trying again..."; sleep 5
  done
  echo
  echo "Published: players get it at their next catalog check."
  echo "The catalog's check runs on every change; a red X here means something needs fixing:"
  echo "  https://github.com/$UPSTREAM/commits/main"
  finish 0
fi

# 7b. Everyone else: the fork's branch, then the pull request (an open one
# for this branch is updated by the push)
if git fetch -q origin "+refs/heads/$BRANCH:refs/remotes/origin/$BRANCH" 2>/dev/null \
   && git diff --quiet "origin/$BRANCH" HEAD -- "$FOLDER"; then
  echo; echo "Nothing to upload: your pull request already has exactly these files."; finish 0
fi
n=0
until out="$(git push -q -f origin "$BRANCH" 2>&1)"; do
  n=$((n + 1))
  if [ $n -ge 4 ] || ! wait_error "$out"; then echo "$out"; fail "couldn't upload to $TARGET."; fi
  echo "Waiting for GitHub to finish your copy..."; sleep 5
done
find_pr() { gh pr list --repo "$UPSTREAM" --head "$BRANCH" --state open --author "$LOGIN" --json url --jq '.[].url' | head -n 1; }
URL="$(find_pr)"
if [ -n "$URL" ]; then
  echo "Your open pull request is updated."
else
  TITLE="$(head -n 1 "$MSGFILE")"
  gh pr create --repo "$UPSTREAM" --base main --head "$LOGIN:$BRANCH" --title "$TITLE" --body-file "$BODYFILE" >/dev/null \
    || fail "couldn't open the pull request."
  URL="$(find_pr)"
fi
echo
echo "Pull request: $URL"
echo "The catalog's check runs there within a few minutes, then the mod is reviewed. Fix anything the check reports and publish again."
[ -n "$URL" ] && gh pr view "$URL" --repo "$UPSTREAM" --web >/dev/null 2>&1
finish 0

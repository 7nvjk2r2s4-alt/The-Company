#!/bin/bash
# web.sh          builds the web version into build/web
# web.sh publish  builds it and puts it online: one fresh commit on gh-pages, a branch that holds nothing else.
#                 It's live about a minute later at https://7nvjk2r2s4-alt.github.io/The-Company/
set -e
cd "$(dirname "$0")/../.."; G=${GODOT:-$HOME/godot/godot}
mkdir -p build/web; touch build/.gdignore
"$G" --headless --path . --export-release "Web" > /tmp/web.txt 2>&1
if grep -iE "error|failed" /tmp/web.txt; then exit 1; fi
ls -la build/web
[ "$1" = publish ] || exit 0
[ -z "$(git status --porcelain)" ] || { echo "Commit first, so the page matches the code."; exit 1; }
url=$(git remote get-url origin); rev=$(git rev-parse --short HEAD); d=$(mktemp -d)
cp build/web/* "$d"/; touch "$d/.nojekyll"; cd "$d"; git init -q -b gh-pages; git add -A
git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit -qm "Web version of $rev"
git push -qf "$url" gh-pages; rm -rf "$d"; echo "Published $rev"

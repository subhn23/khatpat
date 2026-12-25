#!/bin/sh
# Builds the web app and publishes it on the gh-pages branch (GitHub Pages).
set -eu
cd "$(dirname "$0")/.."
flutter build web --release --base-href /khatpat/ --no-web-resources-cdn
url=$(git remote get-url origin)
name=$(git config user.name)
email=$(git config user.email)
from=$(git rev-parse --short HEAD)
site=$(mktemp -d)
if git ls-remote --exit-code --heads origin gh-pages >/dev/null; then
  git clone -q --depth 1 -b gh-pages "$url" "$site"
  git -C "$site" rm -rqf .
else
  git init -q -b gh-pages "$site"
  git -C "$site" remote add origin "$url"
fi
cp -R build/web/. "$site"
touch "$site/.nojekyll"
git -C "$site" add -A
if git -C "$site" diff --cached --quiet; then
  echo "Nothing has changed."
else
  git -C "$site" -c user.name="$name" -c user.email="$email" \
    commit -qm "Web build of $from"
  git -C "$site" push -q origin gh-pages
fi
rm -rf "$site"

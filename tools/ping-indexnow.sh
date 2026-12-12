#!/bin/sh
# Tell the IndexNow engines (Bing, Yandex, Seznam) that pages of the site have changed.
# The workflow .github/workflows/indexnow.yml runs it after each push to main that changes the sitemap,
# once the new sitemap is live; the key file it points at is written by build-demo.py.
# Usage: sh tools/ping-indexnow.sh [base-commit]
#   with a base commit, only the URLs that are new or whose <lastmod> changed since that commit;
#   without one, every URL in the live sitemap.
set -e
KEY=f1faf0b594023c386c5540e7b7fad1a0
HOST=www.dysnet.org
pairs() { sed -n 's:.*<loc>\(.*\)</loc><lastmod>\(.*\)</lastmod>.*:\1 \2:p' | sort; }   # the build writes one <url> per line
if [ -n "$1" ] && git cat-file -e "$1:docs/sitemap.xml" 2>/dev/null; then
  T=$(mktemp -d)
  git show "$1:docs/sitemap.xml" | pairs > "$T/before"
  pairs < docs/sitemap.xml > "$T/after"
  LIST=$(comm -13 "$T/before" "$T/after" | cut -d' ' -f1)
else
  LIST=$(curl -s "https://$HOST/sitemap.xml" | sed -n 's:.*<loc>\(.*\)</loc>.*:\1:p')
fi
[ -n "$LIST" ] || { echo "IndexNow: no page changed, nothing to send"; exit 0; }
echo "$LIST"
URLS=$(echo "$LIST" | sed 's/.*/"&"/' | paste -sd, -)
curl -sS -X POST "https://api.indexnow.org/IndexNow" \
  -H "Content-Type: application/json; charset=utf-8" \
  -d "{\"host\":\"$HOST\",\"key\":\"$KEY\",\"keyLocation\":\"https://$HOST/$KEY.txt\",\"urlList\":[$URLS]}" \
  -w "\nIndexNow: HTTP %{http_code}\n"

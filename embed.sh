#!/bin/sh
# Writes map.html and its fonts into page.blood, as Blood has no way to embed a file. Run it after editing map.html.
cd "$(dirname "$0")" || exit 1
face() { printf '@font-face{font-family:"marrow %s";src:url(data:font/woff2;base64,%s)}\\n' "$1" "$(base64 <"fonts/$1.woff2" | tr -d '\n')"; }
{
  printf '%s\n' '/// Made by embed.sh from map.html and fonts/. Edit those files, not this one.' 'namespace shunt' '' '/// The page `shunt map` prints. The data goes in the place of `/*DATA*/`.'
  printf 'pub const MAP_PAGE: str = "'
  sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/[$]/$$/g' map.html | while IFS= read -r line; do
    if [ "$line" = '/*FONTS*/' ]; then for f in text bold cond torn; do face "$f" | sed 's/"/\\"/g'; done
    else printf '%s\\n' "$line"; fi
  done
  printf '"\n'
} >page.blood

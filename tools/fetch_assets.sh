#!/bin/bash
# Fetch free, openly licensed art into game/assets/ext (not committed; see game/assets/LICENSES.md).
# Every source here is CC0 (public domain) or SIL Open Font Licence.
set -u
OUT=game/assets/ext
mkdir -p "$OUT" /tmp/fa
UA="Mozilla/5.0 (rails-or-roads build)"

kenney() {  # kenney <asset page slug> <dir>
  local page="https://kenney.nl/assets/$1"
  local url
  local html
  html=$(curl -sSL -A "$UA" -w "\nHTTP %{http_code}" "$page")
  # the download button opens a small "consider a donation" box with the real link in it
  url=$(echo "$html" | grep -A60 -iE "id=.inline-download" | grep -oE "href=['\"][^'\"]+['\"]" | sed -E "s/^href=['\"]//; s/['\"]$//" | grep -iE "\.zip|/download" | head -1)
  [ -n "$url" ] && [ "${url:0:1}" = "/" ] && url="https://kenney.nl$url"
  if [ -z "$url" ]; then echo "ASSET MISS kenney $1 $(echo "$html" | grep -A60 -iE "id=.inline-download" | grep -oE "href=['\"][^'\"]+" | tr '\n' ' ')"; return; fi
  echo "ASSET URL kenney $1 $url"
  [ "$1" = car-kit ] && echo "ASSET LINKS $(echo "$html" | grep -A60 -iE "id=.inline-download" | grep -oE "href=['\"][^'\"]+" | tr '\n' ' ')"
  curl -fsSL -A "$UA" -o "/tmp/fa/$1.zip" "$url" || { echo "ASSET MISS kenney $1 download"; return; }
  mkdir -p "$OUT/$2"
  unzip -q -o "/tmp/fa/$1.zip" -d "/tmp/fa/$1"
  # keep the GLB models, their textures and the licence
  find "/tmp/fa/$1" -path "*GLB*" -name "*.glb" -exec cp {} "$OUT/$2/" \;
  find "/tmp/fa/$1" -path "*GLB*" -path "*Textures*" -name "*.png" -exec cp {} "$OUT/$2/" \;
  find "/tmp/fa/$1" -path "*GLB*" -name "colormap.png" -exec cp {} "$OUT/$2/" \;
  find "/tmp/fa/$1" -maxdepth 2 -iname "License*.txt" -exec cp {} "$OUT/$2/LICENSE.txt" \;
  echo "ASSET OK kenney $1 -> $2: $(ls "$OUT/$2" | tr '\n' ' ')"
}

polyhaven_tex() {  # polyhaven_tex <id> <dir>
  local js
  js=$(curl -fsSL -A "$UA" "https://api.polyhaven.com/files/$1") || { echo "ASSET MISS polyhaven $1"; return; }
  mkdir -p "$OUT/$2"
  for map in Diffuse nor_gl Rough; do
    local u
    u=$(echo "$js" | python3 -c "import sys,json;d=json.load(sys.stdin);m=d.get('$map',{});print(m.get('1k',{}).get('jpg',{}).get('url','') or m.get('1k',{}).get('png',{}).get('url',''))")
    [ -n "$u" ] && curl -fsSL -A "$UA" -o "$OUT/$2/${map}.${u##*.}" "$u"
  done
  echo "ASSET OK polyhaven $1 -> $2: $(ls "$OUT/$2" | tr '\n' ' ')"
}

kenney car-kit cars
kenney watercraft-kit boats
kenney nature-kit nature
kenney city-kit-commercial city
polyhaven_tex aerial_grass_rock grass
polyhaven_tex asphalt_02 asphalt

mkdir -p "$OUT/font"
curl -fsSL -A "$UA" -o "$OUT/font/Inter.ttf" "https://github.com/google/fonts/raw/main/ofl/inter/Inter%5Bopsz,wght%5D.ttf" && echo "ASSET OK font Inter" || echo "ASSET MISS font Inter"
curl -fsSL -A "$UA" -o "$OUT/font/OFL.txt" "https://github.com/google/fonts/raw/main/ofl/inter/OFL.txt" || true
du -sh "$OUT"/* 2>/dev/null

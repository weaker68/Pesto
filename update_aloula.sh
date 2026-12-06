#!/usr/bin/env bash
# Renouvelle les tokens des chaînes SNRT (EasyBroadcast) et génère :
#   - <chaine>.m3u8       : un fichier par chaîne en 480p (aloula.m3u8, arryadia.m3u8, ...)
#   - <chaine>_1080p.m3u8 : seulement si le 1080p existe
#   - telemaroc.m3u       : playlist regroupant toutes les chaînes
set -uo pipefail

CHANNELS=(
  "Al Aoula|73_aloula_w1dqfwm"
  "Arryadia|73_arryadia_k2tgcj0"
  "Al Maghribia|73_almaghribia_83tz85q"
  "Assadissa|73_assadissa_7b7u5n1"
  "Arrabia|73_arrabia_hthcj4p"
  "Tamazight|73_tamazight_tccybxt"
)

ORIGIN="https://snrt.player.easybroadcast.io"
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36"
HDRS=(-H "Origin: ${ORIGIN}" -H "Referer: ${ORIGIN}/" -A "${UA}")

get_token() {  # $1 = base ; affiche "token=...&expires=..." ou rien
  local resp q
  resp=$(curl -sS -m 30 "${HDRS[@]}" "https://token.easybroadcast.io/all?url=${1}/playlist_dvr.m3u8" || true)
  q="${resp#*\?}"; q="${q#\?}"; q="$(printf '%s' "$q" | tr -d '\r\n ')"
  if [[ "$q" == token=* && "$q" == *expires=* ]]; then printf '%s' "$q"; fi
}

url_ok() {  # $1 = url ; 0 si HTTP 200
  local code
  code=$(curl -s -o /dev/null -m 20 -w '%{http_code}' "${HDRS[@]}" "$1" || true)
  [[ "$code" == "200" ]]
}

ok=0; fail=0
echo "#EXTM3U" > telemaroc.m3u.tmp

for entry in "${CHANNELS[@]}"; do
  name="${entry%%|*}"; id="${entry##*|}"
  base="https://cdn.live.easybroadcast.io/abr_corp/${id}"
  q="$(get_token "$base")"
  if [[ -z "$q" ]]; then
    echo "ECHEC token: ${name}" >&2; fail=$((fail+1)); continue
  fi
  ok=$((ok+1))
  u480="${base}/corp/${id}_480p/chunks_dvr.m3u8?${q}"
  u1080="${base}/corp/${id}_1080p/chunks_dvr.m3u8?${q}"

  has1080=0
  if url_ok "$u1080"; then
    has1080=1
    printf '#EXTINF:-1 group-title="Maroc",%s 1080p\n%s\n' "$name" "$u1080" >> telemaroc.m3u.tmp
    echo "${name}: 1080p disponible"
  else
    echo "${name}: pas de 1080p"
  fi
  printf '#EXTINF:-1 group-title="Maroc",%s 480p\n%s\n' "$name" "$u480" >> telemaroc.m3u.tmp

  slug="${id#73_}"; slug="${slug%_*}"
  write_variant() {  # $1 = fichier, $2 = bande passante, $3 = resolution, $4 = url
    printf '#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-STREAM-INF:BANDWIDTH=%s,RESOLUTION=%s,FRAME-RATE=25,CODECS="avc1.77.30,mp4a.40.2"\n%s\n' "$2" "$3" "$4" > "$1.tmp"
    mv "$1.tmp" "$1"
  }
  write_variant "${slug}.m3u8" 1600000 854x480 "$u480"
  [[ -f "${slug}_1080p.m3u8" && "$has1080" != 1 ]] && rm -f "${slug}_1080p.m3u8"
  [[ "$has1080" == 1 ]] && write_variant "${slug}_1080p.m3u8" 5000000 1920x1080 "$u1080"
done

if [[ $ok -eq 0 ]]; then
  echo "Echec: aucun token obtenu" >&2; rm -f telemaroc.m3u.tmp; exit 1
fi
mv telemaroc.m3u.tmp telemaroc.m3u
echo "OK: ${ok} chaine(s) mise(s) a jour, ${fail} echec(s)"

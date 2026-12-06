#!/usr/bin/env bash
# Renouvelle le token d'Al Aoula et réécrit aloula.m3u8 (version diagnostic)
set -uo pipefail

ID="73_aloula_w1dqfwm"
BASE="https://cdn.live.easybroadcast.io/abr_corp/${ID}"
ORIGIN="https://snrt.player.easybroadcast.io"
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36"
URL="https://token.easybroadcast.io/all?url=${BASE}/playlist_dvr.m3u8"

echo "== Appel du service de token =="
code=$(curl -sS -m 30 -o resp.txt -w '%{http_code}' \
  -H "Origin: ${ORIGIN}" -H "Referer: ${ORIGIN}/" -A "${UA}" "${URL}" 2>curl_err.txt)
echo "curl exit: $?  http: ${code}"
echo "-- stderr curl --"; cat curl_err.txt
echo "-- reponse (500 premiers caracteres) --"; head -c 500 resp.txt; echo

full=$(cat resp.txt)
if [[ "${full}" != https://*\?*token=* ]]; then
  echo "Echec: reponse inattendue du service de token" >&2
  exit 1
fi

q="${full#*\?}"
cat > aloula.m3u8.tmp <<PLAYLIST
#EXTM3U
#EXT-X-VERSION:3
#EXT-X-STREAM-INF:BANDWIDTH=1586553,RESOLUTION=854x480,FRAME-RATE=25,CODECS="avc1.77.30,mp4a.40.2"
${BASE}/corp/${ID}_480p/chunks_dvr.m3u8?${q}
#EXT-X-STREAM-INF:BANDWIDTH=721382,RESOLUTION=640x360,FRAME-RATE=25,CODECS="avc1.77.30,mp4a.40.2"
${BASE}/corp/${ID}_360p/chunks_dvr.m3u8?${q}
PLAYLIST
mv aloula.m3u8.tmp aloula.m3u8
rm -f resp.txt curl_err.txt
echo "OK: aloula.m3u8 mis a jour"

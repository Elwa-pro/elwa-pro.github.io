#!/usr/bin/env bash
# Contrôle le site en ligne, comme le verrait un visiteur.
set -u
SITE=${1:-https://elwa-pro.github.io}
KO=0
ok()    { echo "ok     $1"; }
echec() { echo "ECHEC  $1"; KO=$((KO + 1)); }
code()  { curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$1"; }
attend() { local c; c=$(code "$2"); if [ "$c" = "$3" ]; then ok "$1 ($c)"; else echec "$1 : $c au lieu de $3"; fi; }

for p in "" simple.html essentiel.html en/ en/simple.html en/essentiel.html ar/ ar/simple.html ar/essentiel.html \
         app.js cv-wahid-el-magaes-fr.pdf cv-wahid-el-magaes-ats-fr.pdf cv-wahid-el-magaes-en.pdf cv-wahid-el-magaes-ats-en.pdf \
         wahid-el-magaes.vcf wahid-el-magaes-en.vcf partage.jpg .well-known/security.txt robots.txt sitemap.xml; do
  attend "/$p répond" "$SITE/$p" 200
done
attend "page inconnue en 404" "$SITE/nexiste-pas" 404
attend "dossier .git inaccessible" "$SITE/.git/config" 404
attend "http renvoie vers https" "${SITE/https/http}/" 301

curl -sI "$SITE/" | grep -qi '^strict-transport-security' && ok "HSTS actif" || echec "HSTS absent"
curl -s "$SITE/" | grep -q 'Content-Security-Policy' && ok "CSP en ligne" || echec "CSP absente en ligne"

jours=$(( ($(date -d "$(echo | openssl s_client -servername "${SITE#https://}" -connect "${SITE#https://}:443" 2>/dev/null | openssl x509 -noout -enddate | cut -d= -f2)" +%s) - $(date +%s)) / 86400 ))
[ "$jours" -gt 7 ] && ok "certificat valable encore $jours jours" || echec "certificat : $jours jours"
echo | openssl s_client -tls1_1 -cipher 'DEFAULT:@SECLEVEL=0' -servername "${SITE#https://}" -connect "${SITE#https://}:443" 2>/dev/null | grep -q 'Cipher is [A-Z]' && echec "TLS 1.1 accepté" || ok "TLS 1.1 refusé"

for u in https://github.com/Elwa-pro/prometheus-grafana-monitoring https://github.com/Elwa-pro/wordpress-docker-compose-nfs https://github.com/Elwa-pro/ospf-anycast-dns-debian; do
  attend "projet ${u##*/}" "$u" 200
done

if command -v google-chrome >/dev/null; then
  for p in simple.html essentiel.html; do
    timeout 60 google-chrome --headless --accept-lang=fr-FR,fr --disable-gpu --no-sandbox --virtual-time-budget=5000 --dump-dom "$SITE/$p" 2>/dev/null | grep -q 'wahid.elmagaes@gmail.com' \
      && ok "/$p s'affiche dans Chrome" || echec "/$p ne s'affiche pas dans Chrome"
  done
  # la langue suit le navigateur et le fuseau horaire du visiteur
  langue() {
    TZ=$2 timeout 60 google-chrome --headless --accept-lang="$1" --disable-gpu --no-sandbox --virtual-time-budget=5000 --dump-dom "$SITE/essentiel.html" 2>/dev/null \
      | grep -oE '<html[^>]*lang="[a-z]+"' | grep -oE '"[a-z]+"' | head -1 | tr -d '"'
  }
  for cas in "fr fr-FR,fr Europe/Paris" "en en-GB,en Europe/London" "ar ar-EG,ar Africa/Cairo"; do
    read -r attendu nav fuseau <<< "$cas"
    vu=$(langue "$nav" "$fuseau")
    [ "$vu" = "$attendu" ] && ok "langue automatique : $attendu ($fuseau)" || echec "langue automatique : $vu au lieu de $attendu ($fuseau)"
  done
fi
echo; echo "$KO échec(s)"; [ $KO -eq 0 ]

#!/usr/bin/env bash
# Contrôle les fichiers du dépôt, sans réseau.
set -u
KO=0
ok()    { echo "ok     $1"; }
echec() { echo "ECHEC  $1"; KO=$((KO + 1)); }
verifie() { if "${@:2}"; then ok "$1"; else echec "$1"; fi; }

PAGES="index simple essentiel en/index en/simple en/essentiel ar/index ar/simple ar/essentiel"

csp_complete() {
  local c; c=$(grep -o 'Content-Security-Policy" content="[^"]*"' "$1") || return 1
  for d in "default-src 'none'" "object-src 'none'" "base-uri 'none'" "form-action 'none'"; do
    [[ $c == *"$d"* ]] || return 1
  done
  # les scripts libres sont interdits
  [[ $(grep -o "script-src [^;]*" <<<"$c") != *unsafe* ]]
}
# chaque script écrit dans la page doit avoir son empreinte dans la CSP
empreintes() {
  python3 - "$1" <<'PY'
import base64, hashlib, re, sys
h = open(sys.argv[1], encoding='utf-8', newline='').read()
for s in re.findall(r'<script>([\s\S]*?)</script>', h):
    e = base64.b64encode(hashlib.sha256(s.encode()).digest()).decode()
    if f"'sha256-{e}'" not in h:
        sys.exit(1)
PY
}
sans_script_exterieur() { ! grep -Eq '<script[^>]+src="?(https?:)?//' "$1"; }
sans_attribut_js()      { ! grep -Eq '<[a-z][^>]* on(click|load|error|mouseover|focus)=' "$1"; }
liens_proteges()        { ! grep -oE '<a [^>]*target="?_blank"?[^>]*>' "$1" | grep -vq noopener; }
sans_http()             { ! grep -oE '(href|src)="http://[^"]*"' "$1" | grep -q .; }
locaux() {
  local d f; d=$(dirname "$1")
  grep -oE '(href|src)="[^"#]+"' "$1" | sed -E 's/^[a-z]+="//; s/"$//; s/[?].*//' | grep -Ev '^(https?:|mailto:|tel:|data:|#|[$])' | sort -u | while read -r f; do
    [ -z "$f" ] || [ -e "$d/$f" ] || { echo "       manque : $f"; exit 1; }
  done
}

for p in $PAGES; do
  f=$p.html
  verifie "$f : CSP stricte" csp_complete "$f"
  verifie "$f : empreinte de chaque script" empreintes "$f"
  verifie "$f : aucun script extérieur" sans_script_exterieur "$f"
  verifie "$f : aucun JavaScript dans les balises" sans_attribut_js "$f"
  verifie "$f : liens externes protégés" liens_proteges "$f"
  verifie "$f : aucun lien en http" sans_http "$f"
  verifie "$f : fichiers liés présents" locaux "$f"
done

sans_js_pdf() { ! grep -aEq '/(JavaScript|JS|OpenAction|Launch|EmbeddedFile)\b' "$1"; }
for f in *.pdf; do verifie "$f : ni script ni pièce jointe" sans_js_pdf "$f"; done

fin=$(sed -n 's/^Expires: //p' .well-known/security.txt)
verifie "security.txt encore valable ($fin)" test "$(date -d "$fin" +%s)" -gt "$(date +%s)"

echo; echo "$KO échec(s)"; [ $KO -eq 0 ]

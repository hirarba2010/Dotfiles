#!/usr/bin/env bash
# sddm-theme: troca o tema do SDDM editando /etc/sddm.conf (pede sudo).
# Uso: sddm-theme miku | sddm-theme teto | sddm-theme   (sem argumento: mostra o atual)

CONF=/etc/sddm.conf
DIR=/usr/share/sddm/themes

atual="$(sed -n '/^\[Theme\]/,/^\[/ s/^Current=//p' "$CONF" 2>/dev/null | head -1)"

if [ -z "$1" ]; then
  echo "Tema atual: ${atual:-nenhum definido em $CONF}"
  echo "Disponíveis: $(ls "$DIR" | tr '\n' ' ')"
  exit 0
fi

tema="${1,,}"                                   # Miku -> miku

# só aceita nomes simples de pasta existente (evita caracteres perigosos no sed)
if ! [[ "$tema" =~ ^[a-z0-9_-]+$ ]] || [ ! -d "$DIR/$tema" ]; then
  echo "Tema '$1' não encontrado em $DIR"
  echo "Disponíveis: $(ls "$DIR" | tr '\n' ' ')"
  exit 1
fi

# backup uma única vez
[ -f "$CONF.bak" ] || sudo cp "$CONF" "$CONF.bak"

if [ ! -f "$CONF" ]; then
  printf '[Theme]\nCurrent=%s\n' "$tema" | sudo tee "$CONF" >/dev/null
elif sed -n '/^\[Theme\]/,/^\[/p' "$CONF" | grep -q '^Current='; then
  sudo sed -i "/^\[Theme\]/,/^\[/ s/^Current=.*/Current=$tema/" "$CONF"
elif grep -q '^\[Theme\]' "$CONF"; then
  sudo sed -i "/^\[Theme\]/a Current=$tema" "$CONF"
else
  printf '\n[Theme]\nCurrent=%s\n' "$tema" | sudo tee -a "$CONF" >/dev/null
fi

echo "SDDM: ${atual:-nenhum} -> $tema (vale no próximo login)"

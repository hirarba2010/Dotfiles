#!/usr/bin/env bash
# theme-apply: troca o tema completo a partir do nome da imagem.
# Uso: theme-apply ~/Themes/Teto.png   (-> tema "Teto")

TEMAS="$HOME/Downloads/Projetos/Dotfiles/Themes/Niri"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
ICONES="Papirus-Dark"      # tema de ícones usado pelo papirus-folders

imagem="$1"
tema="$(basename "${imagem%.*}")"      # Teto.png -> Teto
origem="$TEMAS/$tema"

if [ ! -f "$imagem" ] || [ ! -d "$origem" ]; then
  notify-send "theme-apply" "Imagem ou tema '$tema' não encontrado em $TEMAS"
  exit 1
fi

# 1. Wallpaper
pkill -x swaybg
setsid -f swaybg -m fill -i "$imagem" >/dev/null 2>&1

# 2. Arquivos do tema
# trocar: ~/.config passa a apontar para a pasta do tema (link)
trocar() {
  [ -e "$1" ] || return 0                       # pula o que o tema não tem
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    mv "$2" "$2.bak-$(date +%s)"                # guarda o que já existia
  fi
  ln -sfn "$1" "$2"
}

# copiar: copia só os arquivos do tema; o que o app gerar fica fora do repositório
copiar() {
  [ -d "$1" ] || return 0
  [ -L "$2" ] && rm "$2"                        # se antes era link, vira pasta de verdade
  mkdir -p "$2"
  cp -a "$1"/. "$2"/
}

mkdir -p "$CONFIG/niri"
trocar "$origem/config.kdl" "$CONFIG/niri/config.kdl"
trocar "$origem/Waybar"     "$CONFIG/waybar"
trocar "$origem/Wofi"       "$CONFIG/wofi"
trocar "$origem/Rofi"       "$CONFIG/rofi"
trocar "$origem/Mako"       "$CONFIG/mako"
copiar "$origem/Cava"       "$CONFIG/cava"
trocar "$origem/Fastfetch"  "$CONFIG/fastfetch"
# gtk-3.0 NÃO é trocado de propósito: um gtk.css em ~/.config/gtk-3.0
# sobrepõe o style.css do Wofi. O tema GTK é trocado pelo nome (passo 3).

# 3. Tema GTK pelo nome (Teto -> Teto-GTK, em ~/.themes)
gtk="${tema}-GTK"
if [ -d "$HOME/.themes/$gtk" ]; then
  gsettings set org.gnome.desktop.interface gtk-theme "$gtk"
  for d in gtk-3.0 gtk-4.0; do
    [ -L "$CONFIG/$d" ] && continue             # link para o repositório: não escreve lá
    ini="$CONFIG/$d/settings.ini"
    [ -f "$ini" ] && sed -i "s/^gtk-theme-name=.*/gtk-theme-name=$gtk/" "$ini"
  done
else
  notify-send "theme-apply" "Tema GTK '$gtk' não existe em ~/.themes"
fi

# 4. Recarregar programas (antes das pastas, que demoram)
pkill -x waybar
setsid -f waybar >/dev/null 2>&1
makoctl reload
niri msg action load-config-file

# 5. Cor das pastas do Papirus (sem sudo, em segundo plano: é lento)
arq="$origem/papirus-color"
if [ -f "$arq" ]; then
  cor="$(tr -d '[:space:]' < "$arq")"
  if [ -n "$cor" ] && command -v papirus-folders >/dev/null; then
    setsid -f bash -c '
      papirus-folders -C "$1" --theme "$2" \
        || notify-send "theme-apply" "Falha ao mudar as pastas do Papirus"
    ' _ "$cor" "$ICONES" >/tmp/theme-apply-papirus.log 2>&1
  fi
fi

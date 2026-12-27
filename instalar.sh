#!/bin/sh
# Instala la última versión de Maker Uploader en Linux:
#   curl -fsSL https://raw.githubusercontent.com/amartinezdev/maker-uploader-releases/main/instalar.sh | sh
# Esa es la copia que hay en el repositorio público maker-uploader-releases. No pide permisos de administrador.

url='https://github.com/amartinezdev/maker-uploader-releases/releases/latest/download'

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

# Un dato de la ficha de la versión.
read_field() {
  printf '%s\n' "$sheet" | sed -n "s/.*\"$1\": *\"\([^\"]*\)\".*/\1/p"
}

install() {
  data=${XDG_DATA_HOME:-$HOME/.local/share}
  home=$data/maker-uploader
  app=$home/Maker-Uploader.AppImage
  mkdir -p "$home" "$data/applications" || fail "No se ha podido crear $home."
  chmod 755 "$folder/$file"
  # El icono sale del propio programa.
  (cd "$folder" && "./$file" --appimage-extract 'usr/share/icons/*' >/dev/null 2>&1)
  icon=$(find "$folder/squashfs-root" -name 'maker-uploader.png' -type f -size +0 2>/dev/null | sort | tail -n 1)
  [ -z "$icon" ] || cp "$icon" "$home/icono.png"
  mv -f "$folder/$file" "$app" || fail "No se ha podido instalar en $home."
  cat > "$data/applications/maker-uploader.desktop" <<END
[Desktop Entry]
Type=Application
Name=Maker Uploader
Comment=Prepara modelos 3D y los sube sin publicarlos
Exec="$app"
Icon=$home/icono.png
Categories=Graphics;
StartupWMClass=maker-uploader
Terminal=false
END
  echo 'Listo: Maker Uploader está en el menú de aplicaciones.'
}

# Todo dentro de una función: si la descarga del guion se corta, no se ejecuta a medias.
main() {
  [ "$(uname -s) $(uname -m)" = 'Linux x86_64' ] || fail 'Hace falta un Linux de 64 bits (x86_64).'
  offline='No se ha podido descargar. Comprueba la conexión y vuelve a intentarlo.'

  sheet=$(curl -fsSL --connect-timeout 15 --retry 2 "$url/version-linux-x64.json") || fail "$offline"
  version=$(read_field version)
  file=$(read_field file)
  sha512=$(read_field sha512)
  # El nombre viene de fuera: solo letras, números, puntos y guiones.
  case $file in
    '' | .* | -* | *[!A-Za-z0-9._-]*) fail 'La versión publicada no es válida.' ;;
  esac

  folder=$(mktemp -d "${TMPDIR:-/tmp}/maker-uploader-XXXXXX") || fail 'No se ha podido crear una carpeta temporal.'
  trap 'rm -rf "$folder"' EXIT
  trap 'exit 1' INT TERM
  echo "Descargando Maker Uploader $version..."
  curl -fL --progress-bar --connect-timeout 15 --speed-limit 1 --speed-time 30 --retry 2 -o "$folder/$file" "$url/$file" || fail "$offline"
  hash=$(sha512sum < "$folder/$file")
  [ "${hash%% *}" = "$sha512" ] || fail 'La descarga ha llegado dañada. Vuelve a intentarlo.'

  echo 'Instalando...'
  install
}

main

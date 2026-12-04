#!/usr/bin/env bash
#
# instalar.sh
# Instala el submenu "Comprimir con" (.zip, .rar, .gz) en Thunar.
#
# Uso:
#   bash instalar.sh
#
# No requiere sudo: todo queda en el perfil del usuario.
#   - copia thunar-comprimir.sh a ~/.local/bin
#   - inserta tres acciones en ~/.config/Thunar/uca.xml sin borrar las existentes
#
# Es idempotente: si el submenu ya existe, no lo duplica.

set -u

carpeta_origen="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
nombre_script="thunar-comprimir.sh"

carpeta_bin="$HOME/.local/bin"
ruta_script_instalado="$carpeta_bin/$nombre_script"

carpeta_config_thunar="$HOME/.config/Thunar"
ruta_uca="$carpeta_config_thunar/uca.xml"

nombre_submenu="Comprimir con"

salir_con_error() {
    printf 'Error: %s\n' "$1" >&2
    exit 1
}

pedir_confirmacion() {
    local mensaje="$1"
    local respuesta=""
    printf '%s (s/n): ' "$mensaje"
    read -r respuesta || true
    case "$respuesta" in
        s|S|si|sí|SI|SÍ) return 0 ;;
        *) return 1 ;;
    esac
}

# ---------------------------------------------------------------------------
# Advertencias previas
# ---------------------------------------------------------------------------

echo "Advertencia: Este programa editará el uca.xml de Thunar"
if ! pedir_confirmacion "¿Desea continuar?"; then
    echo "Instalación cancelada."
    exit 1
fi

echo "Advertencia: Este programa creará una acción personalizada en thunar para comprimir en los formatos .zip, rar, y .gz"
if ! pedir_confirmacion "¿Está seguro de querer continuar?"; then
    echo "Instalación cancelada."
    exit 1
fi
echo "Atención: Este programa creará un backup del archivo uca.xlm en caso de que algo falle"
if ! pedir_confirmacion "¿Está seguro de querer continuar?"; then
    echo "Instalación cancelada."
    exit 1
fi

# ---------------------------------------------------------------------------
# Dependencias
# ---------------------------------------------------------------------------

echo "Checking dependencies..."

for herramienta in zip gzip tar python3; do
    command -v "$herramienta" > /dev/null 2>&1 || \
        salir_con_error "falta la dependencia obligatoria: $herramienta"
done

for herramienta_opcional in rar notify-send; do
    command -v "$herramienta_opcional" > /dev/null 2>&1 || \
        echo "  aviso: no se encontró $herramienta_opcional (el formato o el aviso no estarán disponibles)"
done

[ -f "$carpeta_origen/$nombre_script" ] || \
    salir_con_error "no se encontró $nombre_script junto a este instalador"

case "$ruta_script_instalado" in
    *" "*|*"&"*|*"<"*|*">"*) salir_con_error "la ruta contiene caracteres que rompen el XML: $ruta_script_instalado" ;;
esac

# ---------------------------------------------------------------------------
# Instalación del programa
# ---------------------------------------------------------------------------

echo "Instalando acción personalizada..."

mkdir -p "$carpeta_bin"
install -m 755 "$carpeta_origen/$nombre_script" "$ruta_script_instalado" || \
    salir_con_error "no se pudo copiar $nombre_script a $carpeta_bin"

# ---------------------------------------------------------------------------
# uca.xml
# ---------------------------------------------------------------------------

echo "Editando uca.xml..."

mkdir -p "$carpeta_config_thunar"

if [ ! -f "$ruta_uca" ]; then
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<actions>\n</actions>\n' > "$ruta_uca"
fi

grep -q "<actions>" "$ruta_uca" || salir_con_error "uca.xml no tiene etiqueta <actions>"
grep -q "</actions>" "$ruta_uca" || salir_con_error "uca.xml no tiene cierre </actions>"

if grep -q "<submenu>$nombre_submenu</submenu>" "$ruta_uca"; then
    echo "  el submenu \"$nombre_submenu\" ya existe: no se duplica"
else
    marca_tiempo="$(date +%Y%m%d-%H%M%S)"
    cp -- "$ruta_uca" "$ruta_uca.bak-$marca_tiempo" || \
        salir_con_error "no se pudo respaldar uca.xml"
    echo "  respaldo: $(basename -- "$ruta_uca.bak-$marca_tiempo")"

    archivo_bloque="$(mktemp)"
    trap 'rm -f -- "$archivo_bloque"' EXIT

    cat > "$archivo_bloque" <<EOF
<action>
	<icon>package-x-generic</icon>
	<name>ZIP (.zip)</name>
	<submenu>$nombre_submenu</submenu>
	<unique-id>${marca_tiempo}-zip</unique-id>
	<command>$ruta_script_instalado zip %F</command>
	<description>Comprimir la seleccion en un archivo ZIP</description>
	<range></range>
	<patterns>*</patterns>
	<directories/>
	<other-files/>
	<text-files/>
	<image-files/>
	<audio-files/>
	<video-files/>
</action>
<action>
	<icon>package-x-generic</icon>
	<name>RAR (.rar)</name>
	<submenu>$nombre_submenu</submenu>
	<unique-id>${marca_tiempo}-rar</unique-id>
	<command>$ruta_script_instalado rar %F</command>
	<description>Comprimir la seleccion en un archivo RAR</description>
	<range></range>
	<patterns>*</patterns>
	<directories/>
	<other-files/>
	<text-files/>
	<image-files/>
	<audio-files/>
	<video-files/>
</action>
<action>
	<icon>package-x-generic</icon>
	<name>GZIP (.gz)</name>
	<submenu>$nombre_submenu</submenu>
	<unique-id>${marca_tiempo}-gz</unique-id>
	<command>$ruta_script_instalado gz %F</command>
	<description>Un archivo suelto produce .gz; una carpeta o varios producen .tar.gz</description>
	<range></range>
	<patterns>*</patterns>
	<directories/>
	<other-files/>
	<text-files/>
	<image-files/>
	<audio-files/>
	<video-files/>
</action>
EOF

    python3 - "$ruta_uca" "$archivo_bloque" <<'PY'
import sys

ruta_uca, ruta_bloque = sys.argv[1], sys.argv[2]

with open(ruta_uca, encoding="utf-8") as archivo_uca:
    contenido_uca = archivo_uca.read()

with open(ruta_bloque, encoding="utf-8") as archivo_bloque:
    bloque_acciones = archivo_bloque.read()

if "</actions>" not in contenido_uca:
    sys.exit("uca.xml no tiene cierre </actions>")

posicion_cierre = contenido_uca.rindex("</actions>")
contenido_nuevo = (
    contenido_uca[:posicion_cierre]
    + bloque_acciones
    + contenido_uca[posicion_cierre:]
)

with open(ruta_uca, "w", encoding="utf-8") as archivo_uca:
    archivo_uca.write(contenido_nuevo)
PY

    [ $? -eq 0 ] || salir_con_error "no se pudo insertar el bloque en uca.xml"
fi

# ---------------------------------------------------------------------------
# Verificación final
# ---------------------------------------------------------------------------

echo "Revisando nuevamente..."

python3 - "$ruta_uca" <<'PY'
import sys
import xml.etree.ElementTree as ET

ruta_uca = sys.argv[1]
arbol = ET.parse(ruta_uca)
acciones = arbol.getroot().findall("action")
dentro_del_submenu = [
    accion for accion in acciones
    if (accion.findtext("submenu") or "") == "Comprimir con"
]

print(f"  uca.xml válido: {len(acciones)} acciones, {len(dentro_del_submenu)} dentro de 'Comprimir con'")

if len(dentro_del_submenu) != 3:
    sys.exit("se esperaban 3 acciones dentro del submenu")
PY

[ $? -eq 0 ] || salir_con_error "la verificación del XML falló"

[ -x "$ruta_script_instalado" ] || salir_con_error "$ruta_script_instalado no quedó ejecutable"

echo "  programa instalado y ejecutable: $ruta_script_instalado"

case ":$PATH:" in
    *":$carpeta_bin:"*) ;;
    *) echo "  aviso: $carpeta_bin no está en PATH; agregalo si querés usar el script desde la terminal" ;;
esac

echo
echo "Listo. Ciera y reabre Thunar. Da click derecho sobre un archivo y luego busca Comprimir con"

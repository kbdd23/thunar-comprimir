#!/usr/bin/env bash
#
# thunar-comprimir.sh
# Comprime la seleccion actual de Thunar en .zip, .rar o .gz
#
# Uso:
#   thunar-comprimir.sh <zip|gz|rar> <elemento> [elemento...]
#
# Reglas:
#   - El archivo resultante queda junto al primer elemento seleccionado.
#   - Un solo archivo      -> nombre_sin_extension.zip
#   - Una carpeta o varios -> nombre_de_la_carpeta.zip
#   - Nunca sobrescribe: agrega sufijo -1, -2, ...
#   - gzip sobre un archivo unico produce .gz; sobre carpeta o varios produce .tar.gz

set -u

formato_solicitado="${1:-}"

if [ -z "$formato_solicitado" ] || [ "$#" -lt 2 ]; then
    notify-send --icon=dialog-error "Comprimir con" \
        "Selecciona al menos un archivo o carpeta."
    exit 2
fi

shift

primer_elemento="$1"
ruta_absoluta_primer="$(realpath -- "$primer_elemento")"
carpeta_destino="$(dirname -- "$ruta_absoluta_primer")"

# Nombre base del archivo resultante
if [ "$#" -eq 1 ]; then
    nombre_base="$(basename -- "$ruta_absoluta_primer")"
    if [ -f "$ruta_absoluta_primer" ]; then
        nombre_base="${nombre_base%.*}"
    fi
else
    nombre_base="$(basename -- "$carpeta_destino")"
fi

# Varios elementos elegidos directamente en el home: mejor un nombre generico
if [ "$#" -gt 1 ] && [ "$carpeta_destino" = "$HOME" ]; then
    nombre_base="seleccion"
fi

if [ -z "$nombre_base" ]; then
    nombre_base="seleccion"
fi

# Extension y herramienta segun el formato pedido
extension=""
herramienta_compresion=""

case "$formato_solicitado" in
    zip)
        extension="zip"
        herramienta_compresion="zip"
        ;;
    rar)
        extension="rar"
        herramienta_compresion="rar"
        ;;
    gz)
        if [ "$#" -eq 1 ] && [ -f "$ruta_absoluta_primer" ]; then
            extension="gz"
            herramienta_compresion="gzip"
        else
            extension="tar.gz"
            herramienta_compresion="tar"
        fi
        ;;
    *)
        notify-send --icon=dialog-error "Comprimir con" \
            "Formato no soportado: $formato_solicitado"
        exit 2
        ;;
esac

# Nunca sobrescribir: se busca un nombre libre
archivo_destino="$carpeta_destino/$nombre_base.$extension"
contador_sufijo=1
while [ -e "$archivo_destino" ]; do
    archivo_destino="$carpeta_destino/$nombre_base-$contador_sufijo.$extension"
    contador_sufijo=$((contador_sufijo + 1))
done

# Nombres relativos a la carpeta destino, para no guardar rutas absolutas
nombres_relativos=()
for elemento in "$@"; do
    nombres_relativos+=("$(basename -- "$elemento")")
done

cd -- "$carpeta_destino" || exit 1

estado_compresion=0
archivo_error="$(mktemp)"

case "$herramienta_compresion" in
    zip)
        zip -r -q "$archivo_destino" "${nombres_relativos[@]}" > "$archivo_error" 2>&1
        estado_compresion=$?
        ;;
    rar)
        rar a -r "$archivo_destino" "${nombres_relativos[@]}" > "$archivo_error" 2>&1
        estado_compresion=$?
        ;;
    tar)
        tar -c -z -f "$archivo_destino" -- "${nombres_relativos[@]}" > "$archivo_error" 2>&1
        estado_compresion=$?
        ;;
    gzip)
        gzip -c -- "$ruta_absoluta_primer" > "$archivo_destino" 2> "$archivo_error"
        estado_compresion=$?
        ;;
esac

if [ "$estado_compresion" -ne 0 ] || [ ! -s "$archivo_destino" ]; then
    detalle_error="$(tail -n 1 -- "$archivo_error")"
    rm -f -- "$archivo_destino"
    rm -f -- "$archivo_error"
    notify-send --icon=dialog-error "Error al comprimir" \
        "No se pudo crear $(basename -- "$archivo_destino"): ${detalle_error:-error desconocido}"
    exit 1
fi

rm -f -- "$archivo_error"

tamano_final="$(du -h -- "$archivo_destino" | cut -f1)"

notify-send --icon=package-x-generic \
    "Comprimido" \
    "$(basename -- "$archivo_destino") — $tamano_final"

## Script de instalación de acción personalizada en Thunar para entornos XFCE - Linux

**¡Ahora podrás comprimir rápidamente en Linux Mint XCFE usando rar, zip o gz!**

https://github.com/user-attachments/assets/f5f0d3c2-a12d-48f0-9139-7bc1071a219f

Este programa automatiza y gestiona la instalación de una acción personalizada en Thunar para poder comprimir rápidamente archivos sin tener que buscar el comando correcto cada vez.

---

## Instalación
- descomprimir o clonar el proyecto y entrar en la carpeta
- ejecutar `bash instalar.sh`
- responder las dos confirmaciones
- cerrar y volver a abrir Thunar para que cargue el XML nuevo

---

## Requisitos

- XFCE con Thunar 4.18 o superior, porque el submenú en acciones personalizadas no existe en versiones anteriores
- `zip`, `gzip`, `tar` y `python3` para el funcionamiento base
- `rar` si se quiere usar el formato .rar, ya que es propietario y no viene por defecto
- `notify-send` para recibir el aviso de finalización con nombre y tamaño

---

## Uso

- hacer click derecho sobre un archivo o una carpeta
- elegir el submenú "Comprimir con"
- seleccionar .zip, .rar o .gz

---

## Funcionamiento interno de la acción personalizada
La acción no comprime por sí sola: invoca al programa `thunar-comprimir.sh`, que recibe el formato elegido y la selección de Thunar mediante el parámetro `%F`, entra en la carpeta del primer elemento con `cd` y guarda los nombres de forma relativa para no arrastrar rutas absolutas dentro del archivo comprimido.

Por debajo ejecuta los siguientes comandos:

- zip: `zip -r -q "$archivo_destino" "${nombres_relativos[@]}"`
- rar: `rar a -r "$archivo_destino" "${nombres_relativos[@]}"`
- gz (archivo único): `gzip -c -- "$ruta_absoluta_primer" > "$archivo_destino"`
- gz (carpeta o varios): `tar -c -z -f "$archivo_destino" -- "${nombres_relativos[@]}"`

`$archivo_destino`, `$ruta_absoluta_primer` y `${nombres_relativos[@]}` son las variables internas del script, no argumentos que se pasen a mano.

El nombre del archivo resultante sigue estas reglas:

- un archivo suelto produce `nombre.zip` o `nombre.gz`, sin la extensión original duplicada
- una carpeta o una selección múltiple produce `nombre_de_la_carpeta.zip`
- una selección múltiple hecha directamente en el home produce `seleccion.zip`
- si el nombre ya existe, agrega un sufijo numérico (`-1`, `-2`) y nunca sobrescribe

## Detalles del instalador

Es un programa escrito en Bash que instala la acción personalizada y toca solo dos rutas del perfil del usuario, por lo que no requiere sudo:

- `~/.local/bin/thunar-comprimir.sh`, el script que comprime
- `~/.config/Thunar/uca.xml`, donde se declaran las acciones

El flujo de ejecución es el siguiente:

- muestra dos advertencias y pide confirmación con (s/n); si la respuesta no es afirmativa, cancela sin tocar nada
- `Checking dependencies...` verifica `zip`, `gzip`, `tar` y `python3` como obligatorias, y avisa si falta `rar` o `notify-send`
- `Instalando plugin...` copia el script a `~/.local/bin` con permisos 755
- `Editando uca.xml...` respalda el archivo como `uca.xml.bak-AAAAMMDD-HHMMSS` e inserta las tres acciones antes del cierre `</actions>`
- `Revisando nuevamente...` es el único validador real: parsea el XML, cuenta que existan tres acciones dentro del submenú y confirma que el script quedó ejecutable

El instalador es idempotente: si el submenú ya existe en el XML, lo detecta y no lo duplica, así que puede ejecutarse varias veces sin ensuciar la configuración.

Los `unique-id` de cada acción se generan con la fecha del momento de instalación y no vienen fijos en el repositorio, porque dos usuarios con el mismo identificador harían que Thunar confunda las entradas.

---

## Desinstalación

- borrar `~/.local/bin/thunar-comprimir.sh`
- restaurar el respaldo `uca.xml.bak-AAAAMMDD-HHMMSS` sobre `~/.config/Thunar/uca.xml`, o quitar a mano las tres acciones con submenú "Comprimir con"
- cerrar y reabrir Thunar

---

## Notas
* El mensaje del instalador dice "plugin" de forma coloquial, pero técnicamente no lo es: un plugin ThunarX es una librería `.so` compilada que se carga desde el directorio de extensiones del sistema, mientras que este proyecto declara entradas en `uca.xml` y son interpretadas por Thunar al iniciar la sesión.

## Licencia

MIT.

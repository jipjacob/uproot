<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <b>Español</b> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Un desinstalador de apps para el Mac que se lleva también los restos.<br>
  Nativo en Apple silicon, escrito en Swift.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Descargar Uproot</b></a> · macOS 26 o posterior
</p>

Arrastrar una app a la papelera deja en tu disco sus ajustes, cachés y ítems en segundo plano. Uproot elimina la app junto con todo lo que dejó.

- Muestra lo que ha encontrado antes de eliminar nada, y tú decides qué se va
- Traslada las cosas a la papelera, nunca las borra, y te ayuda a sacarlas de nuevo
- Encuentra restos de apps que eliminaste hace mucho tiempo
- Búsqueda exhaustiva opcional de lo que las apps colocan fuera de la Biblioteca: herramientas de línea de comandos, módulos, carpetas con punto
- Te dice lo que no puede eliminar, como una configuración de VPN, y dónde hacerlo
- Elimina apps que requieren una contraseña de administrador, a través del Finder
- Gratuito y de código abierto, sin cuentas, sin seguimiento, sin acceso a la red
- En 14 idiomas: inglés, chino (simplificado y tradicional), japonés, coreano, alemán, francés, español, portugués (Brasil), italiano, neerlandés, polaco, ruso y turco

Uproot es una app nativa de SwiftUI. Funciona en Apple silicon y en Macs Intel con macOS 26.

## Instalación

1. Descarga `Uproot-x.y.z.zip` de la [última versión](https://github.com/jipjacob/uproot/releases/latest).
2. Descomprímelo y arrastra **Uproot** a la carpeta **Aplicaciones**.
3. Abre Uproot. macOS dice que no puede comprobar que la app esté libre de software malicioso. Haz clic en **Aceptar**.
4. Abre **Ajustes del Sistema → Privacidad y seguridad**, desplázate hacia abajo y haz clic en **Abrir igualmente** junto al mensaje de Uproot. Confirma con tu contraseña o con Touch ID.
5. Abre Uproot de nuevo. Te pide **Acceso total al disco** y te muestra los pasos. Puedes elegir **Ahora no**; Uproot sigue funcionando, pero algunos restos se quedan.

Los pasos 3 y 4 solo son necesarios una vez. macOS pregunta porque Uproot es gratuito y no está firmado con un certificado de desarrollador de Apple de pago. Apple lo explica en [Abrir una app de un desarrollador no identificado en el Mac](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac). Todo el código está aquí por si quieres comprobar lo que hace.

### Por qué Acceso total al disco

macOS protege partes de tu Biblioteca, como los datos que otras apps guardan en sus contenedores del sandbox. Sin Acceso total al disco, macOS no permite que ninguna app los mueva, así que se quedarían. Uproot lee estas carpetas solo para encontrar archivos que pertenecen a la app que has elegido.

### Actualización

Descarga la nueva versión y arrástrala a Aplicaciones, sustituyendo la anterior. Tu historial se conserva. Es posible que macOS vuelva a pedir Acceso total al disco; concédelo.

## Uso

**Apps** muestra las apps de tu Mac. Selecciona una, o arrastra una app desde el Finder a la ventana. Uproot muestra la app y todos los archivos relacionados que ha encontrado, agrupados por tipo y con su tamaño. Desmarca lo que quieras conservar, o usa **Seleccionar todo**, y haz clic en **Trasladar a la papelera**.

**Búsqueda exhaustiva** es un botón de la barra de herramientas, desactivado por defecto. Cuando está activada, Uproot busca además:

- carpetas ocultas en tu carpeta de inicio que llevan el nombre de la app, como `~/.docker`, y carpetas en `~/.config` y `/Users/Shared`
- módulos que instaló la app, como módulos de audio y paneles de preferencias
- herramientas de línea de comandos en `/usr/local/bin` que son enlaces a la app
- archivos sueltos que el paquete instalador de la app colocó en `/Library` o `/usr/local`, leídos de la propia lista del instalador

Todo lo que añade una búsqueda exhaustiva está marcado como **Búsqueda exhaustiva** y no se selecciona por ti. Estos lugares pueden contener ajustes que quieras conservar, o archivos que también usa otro software, así que decides tú.

**Restos** busca archivos de apps que ya no están en tu Mac. Aquí no se selecciona nada por ti. Cada entrada muestra cuándo cambiaron por última vez sus archivos: una fecha reciente significa que algo los sigue usando. Las entradas de un desarrollador que aún tiene otra app instalada aparecen por separado, porque esa app puede seguir usándolas.

**Historial** aparece cuando has eliminado algo. Enumera lo que fue a la papelera y lo saca de nuevo con un clic, hasta que vacíes la papelera. Los ítems que necesitaron una contraseña de administrador los movió el Finder; sácalos desde la propia papelera con **Sacar de la papelera** del Finder. El historial indica cuáles son.

La primera vez que una app necesita una contraseña de administrador, macOS pregunta si Uproot puede controlar el Finder. Uproot usa el Finder para mover esos ítems, y el Finder te pide la contraseña.

## Cómo decide Uproot qué eliminar

Un desinstalador que adivina puede eliminar los archivos equivocados. Uproot sigue reglas fijas:

- Solo mira en las carpetas donde las apps guardan sus datos, como `~/Library/Caches`, `Preferences`, `Containers` y `Application Support`, y solo los ítems que están directamente dentro. Tus documentos nunca entran en su ámbito.
- Un archivo pertenece a una app cuando lleva el identificador del paquete de la app o el nombre exacto que ves en la app. Uproot no busca coincidencias en partes de nombres.
- Las apps de Apple y todo lo que se llame `com.apple.*` nunca se eliminan.
- Cuando otra app instalada podría ser la propietaria de un archivo, este se queda, o se muestra sin marcar con el motivo.
- Las herramientas auxiliares que una app incluye pero no escribió, como un Python incorporado o un actualizador, no cuentan: sus archivos pertenecen a ese software esté donde esté instalado.
- Primero va la app. Si macOS se niega a moverla, sus datos se quedan donde están.
- No hay ningún código que borre de forma permanente. Todo va a la papelera.

## Lo que Uproot deja en paz

Uproot te avisa cuando ve una de estas cosas en la app que vas a eliminar, y abre el lugar adecuado por ti:

- Configuraciones de VPN y de filtros de red que añadió una app. macOS las guarda todas juntas en un único archivo protegido, así que elimínalas en Ajustes del Sistema, en VPN.
- Herramientas auxiliares que una app inicia al iniciar sesión. macOS las enumera en General › Ítems de inicio y extensiones.
- Ítems en segundo plano que ya se están ejecutando. Sus archivos van a la papelera, pero siguen ejecutándose hasta que cierres sesión o reinicies.

Y estas cosas nunca las toca ni las lee:

- Tu llavero. Una app puede haber guardado ahí contraseñas o tokens; busca su nombre en Acceso a Llaveros.
- Carpetas entre tus propios archivos, como una carpeta que una app creó en Documentos.
- Carpetas que creó un instalador; una búsqueda exhaustiva ofrece los archivos sueltos del instalador, no sus carpetas.

## Compilar desde el código fuente

Necesitas Xcode 26 o posterior.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

Elige el esquema **Uproot** y ejecútalo. El archivo de proyecto se genera a partir de `project.yml` con [XcodeGen](https://github.com/yonaskolb/XcodeGen); ejecuta `xcodegen generate` después de cambiarlo.

Las reglas para encontrar y eliminar archivos están en el paquete `UprootCore` y tienen sus propias pruebas:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Las traducciones están en `Localization/`, un archivo por idioma; `python3 scripts/make-strings.py` las comprueba y escribe los catálogos de cadenas. `scripts/e2e.sh Uproot <folder>` ejecuta la app compilada contra un Mac simulado: analiza, elimina y restaura una app ficticia. `scripts/release.sh <version>` genera el zip de una versión.

El esquema **Uproot Lite** es una variante con sandbox, conservada para una posible edición para la Mac App Store. El sandbox le impide mover apps instaladas mediante un paquete instalador y los contenedores de otras apps, por lo que no se publica.

## Licencia

[MIT](../../LICENSE)

# YuvoFish

[English](README.md) · **Español**

YuvoFish es un cliente nativo para Sailfish OS de [Yuvomi](https://github.com/ulsklyc/yuvomi),
el organizador familiar autoalojado.

> **No oficial.** YuvoFish no está hecho, avalado ni mantenido por el proyecto
> Yuvomi. Necesitas tu propio servidor Yuvomi (probado con la API de
> Yuvomi 2.98). Informa aquí de los problemas de este cliente, no al proyecto Yuvomi.

## Funciones

- **Calendario**: vista mensual, calendarios familiares y suscripciones, eventos
  recurrentes (editar o borrar una sola vez, esta y las siguientes, o toda la serie),
  adjuntos.
- **Tareas**: estados, prioridades, responsables, listas de comprobación, subtareas,
  comentarios, archivo.
- **Listas de la compra**: categorías, añadido rápido ("2 kg harina"), tachar, enviar
  una lista por correo, importar el menú o la despensa, actualización automática.
- **Menús y recetas**: plan semanal, recetas con foto, ajuste de raciones,
  ingredientes a la lista de la compra, planificar una receta como comida.
- **Notas, contactos, cumpleaños, presupuesto, despensa, inventario, recogida de
  residuos, recompensas y paga, tareas domésticas, salud, turnos, documentos,
  gastos compartidos, recordatorios, enlaces rápidos** y más, mediante páginas
  genéricas de lista, detalle y edición.
- **Administración**: usuarios y permisos, invitaciones, preferencias del hogar,
  copias de seguridad, tokens de API, dispositivos con sesión, canales de
  notificación, pantallas.
- **Cuenta**: perfil, contraseña, verificación en dos pasos.
- **Explorador de la API**: cualquiera de las ~676 operaciones del servidor se puede
  llamar desde la app, así que nada de lo que ofrece el servidor queda fuera de alcance.
- Pantalla de inicio a tu gusto: muestra, oculta y reordena sus secciones y
  módulos (lápiz en su cabecera).
- Búsqueda global, portada con próximos eventos y tareas pendientes, inglés y castellano.

Los módulos desactivados en las preferencias del hogar no se muestran.

## Iniciar sesión

| Modo | Para qué | Notas |
|------|----------|-------|
| Usuario y contraseña | Acceso completo, incluida la administración | Admite 2FA y códigos de recuperación |
| Código de vinculación | Un teléfono que debe quedarse con la sesión abierta | Web → Ajustes → Dispositivos con sesión → Añadir dispositivo. No puede gestionar usuarios. |
| Token de API | Acceso limitado | Solo los módulos y permisos con los que se creó el token |

Para un servidor de tu red local con certificado autofirmado, activa
"Aceptar certificado autofirmado". Los errores SSL se ignoran **solo** para ese servidor.

## Seguridad

- **Las credenciales se guardan en Sailfish Secrets**: el token de API, la
  credencial del dispositivo y las cookies de sesión van a una colección cifrada
  que solo YuvoFish puede abrir y que se desbloquea con el bloqueo del teléfono
  (permiso de Sailjail `Secrets`). El fichero de ajustes guarda solo la dirección
  del servidor y el modo de inicio de sesión. Las versiones anteriores a la
  0.1.0-2 las guardaban en ficheros sin cifrar; en el primer arranque se trasladan
  y se borran. Si no se puede usar Secrets, no se escribe nada y hay que iniciar
  sesión en cada arranque (la página del perfil indica cuál es el caso).
- **La app solo habla con tu servidor**: se bloquean las peticiones, imágenes y
  avatares de cualquier otra dirección, y el token, las cookies y el token CSRF
  solo se añaden a las peticiones para el esquema, host y puerto configurados.
- **Se exige https** a través de internet; `http://` sin cifrar solo se acepta
  para direcciones de la red local (192.168.x, 10.x, 172.16–31.x, 100.64/10,
  `.local`, `.lan`, `.home.arpa`).
- **Los certificados autofirmados** solo se aceptan si lo activas, solo para tu
  servidor, y solo el primer certificado visto (confianza en el primer uso): si
  más tarde aparece otro certificado, se rechaza.
- Si al conectar llega un certificado que no es el de tu servidor (por ejemplo,
  una red que bloquea o intercepta la conexión), la app lo rechaza y lo dice
  claramente; prueba con otra red o con una VPN.
- El texto del servidor se muestra como texto plano (sin HTML), y de los registros
  solo se abren enlaces `http(s)://` y `mailto:` (en el navegador, al pulsarlos).
- El explorador de la API copia las respuestas sin tokens, contraseñas ni códigos,
  vacía el portapapeles un minuto después y pregunta antes de enviar un DELETE.
- **Cerrar la sesión con un token de API lo revoca** en el servidor cuando el
  token puede hacerlo (un token de administrador); si no, la app indica que lo
  revoques desde la web.
- Estas protecciones se comprueban en un dispositivo con `tools/nettest` (24 comprobaciones).
- Las descargas (adjuntos, copias de la base de datos) van a `~/Downloads`, donde
  otras apps pueden leerlas; borra las copias que ya no necesites.

Si pierdes el teléfono, cierra la sesión o revoca el dispositivo o el token desde la web.

## Instalación

Descarga la RPM de tu dispositivo de la
[última release](https://github.com/Jabato01/harbour-yuvofish/releases/latest)
(`aarch64` para la mayoría de teléfonos actuales, `armv7hl` para los de 32 bits más
antiguos, `i486` para el emulador) e instálala con el gestor de archivos de Sailfish o con:

```bash
pkcon install-local harbour-yuvofish-0.1.0-5.aarch64.rpm
```

Comprueba la descarga con `SHA256SUMS`. También se ha pedido su inclusión en
[Sailfish:Chum](https://github.com/sailfishos-chum/main).

## Compilar

Necesitas el [Sailfish SDK](https://docs.sailfishos.org/Tools/Sailfish_SDK/) (sfdk).

```bash
sfdk config target=SailfishOS-5.1.0.11-aarch64
```

```bash
sfdk build
```

La RPM queda en `RPMS/`. Instálala en un dispositivo con `sfdk deploy --sdk` o
cópiala y ejecuta `pkcon install-local harbour-yuvofish-*.rpm` (como devel-su).
Compila para `armv7hl`, `aarch64` e `i486` para cubrir todos los dispositivos.

La app usa solo las API de Qt 5.6 y Silica permitidas en Jolla Harbour
(prefijo `harbour-`, permisos de Sailjail en `harbour-yuvofish.desktop`).

## Estructura del proyecto

```
src/                  C++: cliente HTTP, almacén de cookies, fábrica de red
qml/services/Api.qml  Sesión, usuario actual, miembros, preferencias (singleton)
qml/pages/            Una página por pantalla; CollectionPage/ItemPage/FormDialog son el motor genérico
qml/js/Modules.js     Configuración de los módulos genéricos (rutas, campos, acciones)
qml/js/Catalog.js     Todas las operaciones de la API, para el explorador (generado)
translations/         Ficheros de Qt Linguist
tools/                Scripts de ayuda (Python 3 sin dependencias, y node)
rpm/                  Spec y registro de cambios
```

## Scripts de mantenimiento

```bash
python3 tools/check.py
```
Comprobaciones estáticas del QML/JS (necesita `node`): sintaxis de cada bloque JS,
paréntesis, enlaces entre páginas, tipos desconocidos, propiedades ocultadas.

También señala JavaScript posterior a ES5 y API posteriores a Qt 5.6, que el
motor QML del teléfono rechaza, y componentes usados sin `import "../components"`.

`tools/qmlcheck/` es un pequeño programa Qt que compila cada fichero QML de la app
instalada con el Qt y el Silica del propio dispositivo. Compílalo en el target del
SDK (`sb2 qmake && sb2 make`), cópialo al teléfono y ejecuta
`/tmp/qmlcheck /usr/share/harbour-yuvofish/qml` como `defaultuser`.

`tools/nettest/` comprueba en un dispositivo real adónde van las credenciales,
usando el propio código de red de la app: `server.py` arranca un servidor de prueba
(https con certificado autofirmado como "tu" servidor, http en otro puerto como
"otro host"), y `nettest` comprueba que solo se llega al servidor propio, que el
token, las cookies y el token CSRF solo llegan al servidor propio, que se rechaza
http fuera de la red local, que un certificado autofirmado se rechaza salvo que se
permita y entonces queda fijado, y que más tarde se rechaza un certificado distinto.
Compílalo en el target del SDK como qmlcheck, arranca `server.py --cert a`
(accesible desde el teléfono como localhost:18443 y 127.0.0.1:18445, por ejemplo con
`ssh -R`), ejecuta `HOME=/tmp/nettest-home ./nettest phase1`, reinicia el servidor
con `--cert b` y ejecuta `phase2`.

```bash
node tools/apicheck.js openapi.json
```
Construye el cuerpo que enviaría cada formulario y cada página propia (a partir de
`qml/js/Modules.js`) y lo comprueba con el documento OpenAPI del servidor: campos
desconocidos, campos obligatorios que faltan, tipos incorrectos y valores fuera de
una lista. Saca `openapi.json` de `/api/v1/openapi.json` de tu servidor (necesita
una sesión iniciada o un token de API); `--all` lista también los formularios sin problemas.

**Autotest para desarrollo**: con la app cerrada, añade `dev\selftest=true` bajo
`[app]` en `~/.config/harbour-yuvofish/harbour-yuvofish.conf` y abre la app. En
lugar de la página principal abre una página de prueba que, en cada sección, crea
un registro llamado "YuvoFish test …", lo edita y lo vuelve a borrar, con los mismos
cuerpos que envían los formularios de la app; lo que el servidor no deja borrar (por
tener historial) se archiva, y al final se limpian los restos de pasadas anteriores.
Se saltan las secciones que llegan a otras personas o a servicios externos. Los
resultados salen en la página, en el registro (`journalctl | grep SELFTEST`) y en
`dev\selftest_failures` del mismo fichero; el ajuste se desactiva solo, así que la
prueba se ejecuta una vez. Al terminar, desliza hacia abajo y pulsa "Open the app".
**Escribe en el servidor en el que has iniciado sesión**: úsalo en un servidor de
pruebas o cuando no te importe.

```bash
python3 tools/i18n.py extract es
```
Lista las cadenas sin traducción al castellano; añádelas a `tools/i18n_es.json` y luego:

```bash
python3 tools/i18n.py build es
```
Esto escribe `translations/harbour-yuvofish-es.ts`, el fichero base en inglés y
`qml/js/TranslatableStrings.js`, para que `lupdate` conserve las cadenas que se
muestran mediante `qsTranslate` con una variable. Un idioma nuevo es otro
`i18n_<idioma>.json` más una entrada en `TRANSLATIONS` de `harbour-yuvofish.pro`.

```bash
python3 tools/gen_catalog.py /ruta/a/yuvomi > qml/js/Catalog.js
```
Regenera `qml/js/Catalog.js` a partir de una copia del servidor Yuvomi, cuando cambia la API.

```bash
python3 tools/gen_icons.py
```
Vuelve a dibujar los iconos PNG.

## Publicar

1. El repositorio es <https://github.com/Jabato01/harbour-yuvofish>; el spec apunta ahí.
2. Actualiza `Version` o `Release` en el spec y añade una entrada a `rpm/harbour-yuvofish.changes`.
3. Etiqueta la versión (`git tag v0.1.0-5`), compila las RPM para todas las
   arquitecturas y adjúntalas a una release de GitHub.
4. **Sailfish:Chum**: pide la inclusión del paquete en el
   [repositorio comunitario Chum](https://github.com/sailfishos-chum/main); el spec ya
   lleva los metadatos de Chum.
5. **OpenRepos**: crea una aplicación en <https://openrepos.net> y sube las RPM.
6. **Jolla Harbour** (opcional): pasa antes el validador de Harbour (`sfdk check`).
   Harbour puede rechazar una app que habla con servidores autoalojados cualesquiera
   o que usa la opción de "ignorar errores SSL"; Chum y OpenRepos no tienen esas reglas.

## Licencia

MIT, ver [LICENSE](LICENSE). Yuvomi tiene licencia MIT de sus autores; YuvoFish es
un proyecto independiente y el nombre Yuvomi se usa solo para indicar con qué
servidor funciona.

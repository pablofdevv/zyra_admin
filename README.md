# Zyra Admin

Recurso de administración para servidores FiveM (GTA V, roleplay). Incluye un panel de staff con interfaz web, herramientas de moderación, gestión de jugadores y un bot de Discord para comandos y registros.

- Versión: 1.14.4 (según `fxmanifest.lua`)
- Autor declarado: zyra-store
- Descripción declarada: "Admin menu for FiveM"

## Funcionalidades

Verificadas en la configuración y en el código del recurso:

- Panel de administración con interfaz web (`web/`, compilada en `web/assets/`).
- Gestión de staff: grupos y miembros con permisos (`config/permissions.json`) y sesiones de servicio (duty).
- Moderación: baneos, advertencias y encarcelamiento (`jail`) con modo por fecha o por tiempo de juego.
- Reportes de jugadores, notas por jugador y registros de eventos.
- Teletransporte, bring, spectate, noclip y creación de vehículos.
- Zonas, blips, props y mapa personalizado (`custom_map` en `config/config.json`).
- Registros de actividad enviados a Discord y bot con comandos de barra (`config/discord.json`).
- Extensión mediante addons y funciones propias en `config/custom_functions/`.
- Traducciones en varios idiomas (`locales/`); el idioma por defecto está en `config/config.json`.

## Tecnologías y dependencias

Dependencias declaradas en `fxmanifest.lua`:

- `oxmysql` (obligatoria, base de datos).
- `ox_lib` (scripts compartidos `@ox_lib/init.lua`; `shared/init.lua` comprueba la versión mínima 3.32.1).
- Runtime de Node.js 22 (`node_version '22'`), necesario para `server/index.js`.

Integraciones detectadas en `bridge/` (se usan según lo instalado en el servidor):

- Framework: qbx_core, qb-core, es_extended.
- Inventario: ox_inventory, qb-inventory y otros indicados en `bridge/`. Detección automática con `inventory.auto_detect`.
- Notificaciones: ox_lib, okokNotify, mythic_notify, is_ui.
- Voz: pma-voice, mumble-voip, saltychat.
- Vehículos y combustible: illenium-appearance, ti_fuel, lc_fuel, qb/qs vehiclekeys y otros, según `bridge/client/`.
- Garajes: jg-advancedgarages.

## Requisitos previos

- Servidor FiveM con soporte para `fx_version 'cerulean'` y `lua54`.
- Base de datos MySQL o MariaDB accesible desde `oxmysql`.
- Framework compatible (qbx_core, qb-core o es_extended) y `ox_lib`.
- Opcional: aplicación de Discord para el bot (ver `config/api.example.json`).

## Instalación

1. Copiar la carpeta del recurso al directorio `resources` del servidor.
2. Instalar las dependencias: `oxmysql`, `ox_lib` y el framework del servidor.
3. Añadir en `server.cfg` (ajustar el nombre a la carpeta real):

   ```
   ensure oxmysql
   ensure ox_lib
   ensure zyra_admin
   ```

4. Base de datos: `sql/install.sql` crea 17 tablas con prefijo `zyra_admin_` (grupos, miembros, baneos, advertencias, jail, zonas, blips, props, chats, eventos, medios, notas, registros de staff, sesiones de duty y historial de coordenadas). Con `install_sql_automatically: true` en `config/config.json` se intenta la instalación automática; si no se usa, importar el archivo manualmente.
5. Crear `config/api.json` a partir de `config/api.example.json` y rellenar las claves reales.
6. Revisar `config/config.json` (owners, branding, inventario, locales, cárcel, mapa) antes de iniciar el servidor.

## Configuración

| Archivo | Contenido |
| --- | --- |
| `config/config.json` | Opciones generales: propietarios, branding, notificaciones, inventario, vehículos, cárcel, advertencias, mapa, comandos y teclas, registros, idioma. |
| `config/api.example.json` | Plantilla de claves de servicios externos (fivemanage, bot de Discord, TURN de Cloudflare). |
| `config/api.json` | Claves reales. No versionar. |
| `config/discord.json` | Bot de Discord: presencia, comandos de barra y opciones. |
| `config/permissions.json` | Permisos del sistema y permisos personalizados de addons. No modificar los permisos del sistema. |
| `config/moderation.lua` | Reglas de moderación. |
| `config/teleports.lua` | Puntos de teletransporte. |
| `config/help.lua` | Contenido de la ayuda del panel. |
| `config/themes.css` | Temas visuales del panel. |
| `config/commands/cl_commands.lua` | Comandos del cliente. |
| `config/custom_functions/` | Puntos de extensión (ver `AGENTS.md` de esa carpeta, nota para desarrolladores). |
| `config/constants/` | Listas de blips y modelos de peds. |
| `locales/*.json` | Traducciones. |

Variables de servidor (convars) leídas por el código, que deben definirse en `server.cfg` sin incluir sus valores en el repositorio: `mysql_connection_string`, `zyra_admin_api_key`, `steam_webApiKey`, `web_baseUrl`, `voice_externalAddress`, `mumble_adminPass`, `mumble_allowExternalConnections`, `mumble_disableServer`, `ac_callback_debug`.

## Uso

Comandos definidos en `config/config.json` (cada uno puede desactivarse con `enabled`):

- `/admin`: abre el panel de administración (tecla asignable).
- `/zyra`: abre el menú rápido (tecla asignable).
- `/ltpm`: teletransporte a marcador (tecla asignable).
- `/back [jugador]`: vuelve a la última posición (tecla asignable).
- `/ltp [jugador | x y z]`: teletransporte a jugador o coordenadas.
- `/bring [jugador]`: trae a un jugador.
- `/report`: abre el formulario de reportes (tecla asignable).
- `/noclip`: alterna noclip (tecla asignable).
- `/spectate`, `/staff`, `/ban`, `/jail`, `/sentence`, `/admincar`.

Comando de consola en `server/modules/props.lua`: `migratev1props` (migración de props de la versión 1).

Comandos de barra del bot de Discord (`config/discord.json`): `ban`, `kick`, `giveitem`, `revive`, `getaccountbalances`, `setaccountbalance`, `jail`, `log`, `totalplayers`, `setstatus`, `staff`, `clearlogchannel`, `screenshot`, `unban`, `bans`, `playerlist`, `spawn_vehicle`.

Eventos de red: 12 `RegisterNetEvent` en los módulos Lua y 3 `RegisterNUICallback` para la interfaz. No se documentan aquí de forma exhaustiva.

## Estructura de carpetas

- `fxmanifest.lua`: manifiesto del recurso.
- `shared/`: inicialización y utilidades compartidas.
- `client/`: lógica de cliente (`cl_main.lua`, `modules/`, `utils/`).
- `server/`: lógica de servidor (`sv_main.lua`, `modules/`, `utils/`), `index.js` (backend Node), `helper.cjs`, `vendor/`.
- `bridge/`: adaptadores de framework, inventario, voz, notificaciones, vehículos y garajes.
- `config/`: configuración, comandos, anticheat, logs, hooks y funciones personalizadas.
- `sql/`: esquema de base de datos.
- `locales/`: traducciones.
- `web/`: interfaz del panel (`index.html`, `assets/` como salida de compilación, fuentes e imágenes).
- `logs/`: carpeta de registros locales (solo se conserva `.gitkeep`).
- `.cache/`: contiene `vehicle-models.json` (lista de modelos de vehículos). No aparece referenciado por nombre en el código revisado; se trata como caché y no se versiona.

`server/vendor/` contiene código de terceros incluido en el recurso. El archivo `server/vendor/discord_sdk.cjs` es un bundle minificado sin cabecera de origen ni licencia verificada.

## Estado

- La instalación no se ha probado: no es posible ejecutar un servidor FiveM en el entorno de preparación de este repositorio.
- Las claves de `config/api.json` y los propietarios de `config/config.json` (`license2:XXXX...`) son marcadores. Sustituirlos por valores reales en el servidor.
- Archivos de copia de seguridad dentro del árbol: `config/themes.css.bak-eleven` y `web/index.html.bak-darkpersist`. `web/**/*` está incluido en `files` del manifiesto, por lo que el `.bak` de `web/` se empaquetaría. Están excluidos del control de versiones por `.gitignore`, pero no se han eliminado.
- `config/config.json` contiene `"defaul_notification_position"` (posible errata en la clave); no verificado si el código la lee con ese nombre.
- `config/config.json` indica que las teselas de `cdn.zyra.cc` están caídas y usa una imagen como mapa; no verificado en ejecución.
- `force_resource_shutdowns` contiene el valor de ejemplo `_resource_name_`.
- El enlace de invitación de Discord aparece en `config/config.json`, `config/custom_functions/client.lua` y `web/index.html`.
- `server/index.js` es un bundle minificado; no se ha revisado su lógica en detalle.
- `web/assets/` contiene archivos de terceros de editor y resaltado de sintaxis, no revisados individualmente.

Pendiente:

- Confirmar la versión mínima de `ox_lib` y del framework soportado.
- Confirmar cómo se cargan `bridge/server/*.lua` y `bridge/framework.lua`: no aparecen en `server_scripts` ni `shared_scripts` del manifiesto, y no se ha localizado su carga explícita.
- Verificar la clave `defaul_notification_position` y el resto de opciones de `config/config.json` contra el código.
- Confirmar el origen y la licencia de `server/vendor/` y de `server/index.js`.
- Ejecutar pruebas en un servidor de desarrollo con la base de datos instalada.

## Créditos y avisos de terceros

Sin créditos verificados. Los archivos de `server/vendor/` deben revisarse para identificar su origen antes de publicar.

## Licencia

La licencia de este recurso no está definida por el propietario. Hasta que se publique una licencia, no se concede permiso de uso, copia ni distribución fuera de lo que el propietario autorice.

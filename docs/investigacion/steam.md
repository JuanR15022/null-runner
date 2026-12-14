# Investigación: qué exige Steam (25 nov 2026, v2.2)

Hecha por un subagente de investigación (Claude Sonnet 5.5) sobre páginas oficiales de Steamworks. Lo marcado NO CONFIRMADO no salió
en las páginas leídas: comprobarlo en Steamworks antes de usarlo.

## Proceso (solo el dueño de la cuenta)
- Firmar NDA y acuerdo de distribución; pagar Steam Direct (100 USD por producto); datos bancarios, fiscales e identidad (el titular
  debe coincidir con el nombre legal; la verificación fiscal puede tardar hasta 30 días).
- Esperas: 21 días entre el pago y poder lanzar; página «próximamente» pública al menos 2 semanas antes. Revisión de página y de build: 1–5 días.
- App ID y depots/SteamPipe: NO CONFIRMADO el detalle (el App ID se crea al pagar; el build se sube con steamcmd/SteamPipe).
- Encuesta de contenido: genera la clasificación por edades; hay que declarar todo contenido adulto presente en el build.
- IA: el contenido pre-generado con IA durante el desarrollo (arte, sonido, texto, traducción) se declara en la encuesta; el generado en vivo exige describir salvaguardas.

## Imágenes (partner.steamgames.com/doc/store/assets; medidas vigentes desde agosto de 2024)
| Pieza | Tamaño |
|---|---|
| Header Capsule | 920x430 |
| Small Capsule | 462x174 |
| Main Capsule | 1232x706 |
| Vertical Capsule | 748x896 |
| Page Background (opcional) | 1438x810 |
| Library Capsule | 600x900 |
| Library Header | 920x430 |
| Library Hero | 3840x1240 (png) |
| Library Logo | 1280 de ancho y/o 720 de alto (png transparente) |
| Shortcut icon | 256x256 (ico o png) |
| App icon | 184x184 (jpg) |
| Capturas | mínimo 1920x1080, 16:9 (cantidad mínima NO CONFIRMADA; se asume 5) |
Las cápsulas llevan solo el logo y arte del juego (detalle de prohibiciones: «Graphical Asset Rules», NO CONFIRMADO aquí).

## Texto de la página
Sin enlaces externos, sin imitar la interfaz de Steam, sin promocionar otros juegos. Límite de la descripción corta: NO CONFIRMADO (se asume 300 caracteres).

## Steam Cloud (Auto-Cloud, sin código)
Definir cuota y número de archivos, publicar, y luego: Root = WinAppDataRoaming, Subdirectory = Godot\app_userdata\NULL--RUNNER, Pattern del archivo
de guardado, Recursive según haga falta. No sincronizar ajustes de vídeo ni cosas propias de cada máquina.

## Steam Deck «Verified»
Control completo con mando sin tocar ajustes; glifos del dispositivo (nunca de teclado con mando); teclado en pantalla si hay que escribir;
30 fps a 1280x800 con ajustes por defecto; 1280x800 o 1280x720; fuente mínima 9 px a 1280x800 (recomendado 12); sin launcher ni avisos de sistema.

## Logros
Nombre de API e iconos 256x256 logrado/no logrado: NO CONFIRMADO en esta lectura (es lo habitual en Steamworks).

## GodotSteam
Repositorio en Codeberg (codeberg.org/godotsteam/godotsteam; el de GitHub está archivado). Licencia MIT. Hay módulo (compilar motor) y GDExtension
precompilada. Versión vista: 4.24; desde la 4.20 apuntan a Godot 4.7. Nombres exactos de la API y comportamiento sin Steam: NO CONFIRMADO.

## Expectativas de calidad (conocimiento general, sin fuente)
Gráficos: ventana/completa/sin bordes, resolución, V-Sync, límite de fps, escala de interfaz, brillo. Audio: maestro/música/efectos. Controles: remapeo,
glifos, sensibilidad, zona muerta, vibración. Accesibilidad: subtítulos, tamaño de texto, daltonismo, reducir destellos y sacudidas. Pausa al perder el foco, guardado seguro.

## Fuentes
- https://partner.steamgames.com/doc/store/assets
- https://partner.steamgames.com/doc/gettingstarted/onboarding
- https://partner.steamgames.com/doc/gettingstarted/contentsurvey
- https://partner.steamgames.com/doc/features/cloud
- https://partner.steamgames.com/doc/steamdeck/compat
- https://codeberg.org/godotsteam/godotsteam

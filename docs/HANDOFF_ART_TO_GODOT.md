# Subsuelo B · Portada, menú y prólogo v2

Esta versión reemplaza la cinemática del relevo anterior. La escena de prueba `res://tools/Portada.tscn` hereda el flujo de campaña de `scripts/Main.gd` mediante `tools/Portada.gd`. Se ejecuta con F6 o mediante `tools/SubsueloB.cmd` en Windows. La escena principal sigue siendo la original. Ambas usan el mismo guardado cuando se ejecutan en el proyecto real.

## Relevo para Antigravity

Probar la escena alternativa y, al integrar, trasladar el menú y el reproductor a la ubicación definitiva. Conservar la comprobación de partida guardada y la confirmación antes de reemplazarla. Nueva partida reproduce la película y entra en Semana 1. Ver prólogo vuelve al menú. Esc o Intro permiten omitirlo, también se puede pulsar la indicación de la esquina superior derecha. El prólogo de cinco láminas sigue disponible en la escena original. Evitar la reproducción de ambos en cadena.

Las rutas gráficas parten de `res://assets/sprites/`.

| Archivo | Medida | Uso |
|---|---|---|
| title/cover.png | 480×270 | Portada sin controles |
| title/menu.png | 480×270 | Fondo de menú |
| title/options.png | 606×156 | 6 filas de botones de 202×26, columnas normal, foco y deshabilitado |
| title/confirm.png | 208×126 | Aviso de reemplazo |
| title/skip.png | 88×16 | Omitir |
| prologue/film/shot_01.png a shot_20.png | 2880×2700 cada una | 6 columnas × 10 filas de 480×270 por plano, 10 FPS |
| prologue/film/prologue.wav | 120 s | PCM mono de 16 bits a 24 kHz |
| prologue/film/timeline.json | 20 entradas | Texto y tiempos generados desde SCRIPT |

Regenerar con `python -B tools/gen_prologue.py` y `python -B tools/gen_title.py`. Los dos scripts requieren Pillow y NumPy. Las capas opcionales de `tools/gen_backgrounds.py` mantienen la salida normal de las láminas. Para Windows, la copia de revisión es `preview/SubsueloB-Prologo-v2.mp4`. Las vistas 1920×1080 están en `preview/cover_4x.png` y `preview/menu_demo_4x.png`. El menú añade papeles en movimiento en tiempo real. La narración va en subtítulos, sin locución.

Se verificaron 109 PNG, 100 muestras contra el generador y la decodificación completa del MP4. Godot 4.8 en modo headless cargó las 20 hojas en una copia aislada, reprodujo el inicio, permitió omitir y volver, pasó a la primera semana y abrió el escritorio con un guardado temporal. La prueba de persistencia usó una ruta de prueba porque el entorno no permitía escribir en user://. Queda la revisión interactiva con el dispositivo de audio y el guardado real. Para una exportación empaquetada incluir todas las hojas y el WAV, que se cargan por ruta.

---

# Relevo anterior · Fondos y prólogo de dos minutos

Esta entrega sigue el manifiesto de sprites de v0.2.0-alpha y las cinco rutas de data/prologue.json. Las rutas de esta sección parten de `res://assets/sprites/`. Se conserva más abajo el relevo anterior como referencia. Para el fondo de mesa tiene prioridad `desk/desk_pov_bg.png`.

| Fondo | Medida | Cuadros |
|---|---|---|
| desk/desk_pov_bg.png | 480×270 | 1 |
| prologue/scene_01_water_crisis.png | 480×270 | 1 |
| prologue/scene_02_unification_rosy.png | 480×270 | 1 |
| prologue/scene_03_proletarian_offer.png | 480×270 | 1 |
| prologue/scene_04_nobody_power.png | 480×270 | 1 |
| prologue/scene_05_cut_to_basement.png | 480×270 | 1 |

Los fondos son opacos. Cada copia de control en `preview/` usa el mismo nombre con sufijo `_x4.png`. Ver `preview/backgrounds.png` para compararlos. El nuevo escritorio deja libre el centro superior para la lámpara, la esquina inferior derecha para la bandeja y una ventanilla en (51, 15) para el montacargas. Los objetos se integran por separado.

## Cinemática «La última gota»

La copia para ver fuera del motor es `preview/SubsueloB-Prologo.mp4` (H.264/AAC, 960×540, escala entera ×2). El máster de píxeles es la secuencia PNG. La narración en primera persona está impresa en los cuadros. La música y los efectos son originales. No hay locución. El guion adapta la cronología del manual y el prólogo sin editar los datos narrativos.

Para integrar la versión larga en Godot, usar las 20 hojas consecutivas `prologue/film/shot_01.png` a `prologue/film/shot_20.png`. Cada hoja mide 2880×2700, con 6 columnas y 10 filas de 480×270, orden de lectura por filas a 10 FPS. Son 60 cuadros por plano y 120 segundos en total. El índice editable `prologue/film/timeline.json` indica archivo, tiempo inicial y texto de cada plano. Incluir ese JSON en la exportación si se lee en tiempo de ejecución. Usar una sola vez `prologue/film/prologue.wav` (mono PCM 16 bits, 24 kHz) como reloj. Para el cuadro global n entre 0 y 1199, usar hoja 1 + floor(n/60) y cuadro local n % 60. Cargar la hoja actual y la siguiente, liberar la anterior. Usar compresión sin pérdida, nearest y sin mipmaps. No superponer el texto del prólogo corto. Al terminar, pasar a la primera semana.

Generación desde la raíz con Pillow y NumPy, después de generar el kit base y el escritorio inicial

```powershell
python -B tools/gen_backgrounds.py
python -B tools/gen_prologue.py
```

El segundo comando también genera el MP4 en Windows mediante Media Foundation y `tools/win_mp4.py`. Se verificaron los 98 PNG del árbol de sprites, todos con colores visibles de Endesga 32 y alfa binario. Se decodificaron los 1200 cuadros del MP4 y la pista de audio completa. La integración y la prueba en Godot quedan pendientes.

## Relevo anterior · Escritorio y cambio de semana

Relevo gráfico de v0.2.0-alpha. Arte original MIT. El plan asigna la integración a Antigravity. Al producir estas piezas todavía no había un SPRITE_MANIFEST.md. Estas medidas y rutas son la propuesta para conectar las escenas. El prólogo y los retratos de visitantes quedan fuera de esta entrega.

## Prompt de relevo para Antigravity

Integrá en Godot 4.8 el escritorio y las transiciones que se detallan abajo. Usá el viewport de 480×270, escalado entero, filtrado nearest, sin mipmaps y posiciones enteras. Conservá los expedientes, sus efectos y el guardado. Reemplazá la lupa y los botones de veredicto por lectura manual y sellos arrastrables según el plan. No superpongas el shader anterior a estas piezas porque altera la paleta y la iluminación ya dibujada. Verificá que se pueda leer el documento junto al manual, cancelar un arrastre fuera del papel sin emitir veredicto y aplicar una sola marca por expediente. Probá las dos transiciones sin bucle y la reanudación de una partida. Las carpetas de vista previa son solo para control visual.

## Coordenadas y texturas

Todas las rutas parten de `res://assets/sprites/`. Las posiciones son esquinas superiores izquierdas con `centered = false`. Cada archivo es un cuadro estático salvo que se indique una grilla. No recortar los márgenes transparentes.

| Archivo | Tamaño en px | Uso |
|---|---|---|
| desk/desk_bg.png | 480×270 | Base en (0,0). Tapete y soporte vacíos. |
| desk/lamp.png | 384×80 | 4×1 de 96×80 en (69,0). A 5 FPS repetir índices 0,0,1,2,0,0,0,3,2,0. |
| props/notebook_closed.png | 40×48 | Kit base. Reposo en (107,143). |
| props/notebook_open.png | 146×112 | Abierta en (71,108). Títulos locales en (11,9) y (81,9). Texto desde (11,19) y (81,19), paso de 9 px. |
| props/document_closed.png | 64×64 | Carpeta en (4,87). Rotular el código corto en (8,27) local. |
| props/document_open.png | 123×154 | En (229,85). Cuerpo local desde (14,29) con 97×88 px. Paginar y ampliar para lectura. |
| props/seal_mh.png, props/seal_reg.png | 26×18 | Emblema local (10,4). Usar el símbolo declarado en la pieza, incluso si es anacrónico. Membrete a partir de (39,9). |
| props/bribe.png | 64×40 | Sobre en (8,185) solo cuando el expediente tenga oferta. |
| props/photo_front.png, props/photo_back.png | 108×69 | Foto de la cuenca. Intercambiar las caras sin espejar texto. Mostrar el testimonio completo al ampliar el reverso. |
| props/stamp_exhibit.png, props/stamp_exhibit_pressed.png | 32×32 | Reposo en (407,90) y presión. |
| props/stamp_reserve.png, props/stamp_reserve_pressed.png | 32×32 | Reposo en (407,141) y presión. |
| props/stamp_destroy.png, props/stamp_destroy_pressed.png | 32×32 | Reposo en (407,192) y presión. |
| props/ink_exhibit.png, props/ink_reserve.png, props/ink_destroy.png | 64×22 | Marca correspondiente en (28,122) local del papel. |

Los cuatro objetos cerrados o en reposo del kit original se regeneran con el generador base. Los objetos de la escena deben conservar su propia posición después de soltarlos. Para el sello, tomar el mango en (16,9), detectar contacto en (16,28), mostrar la variante presionada durante 0,3 s y fijar la tinta al documento. La demostración usa una sombra sólida de tinta abisal desplazada (+3,+3). El texto abreviado de la maqueta es ilustrativo. Los textos reales provienen de los JSON.

## Cambio de semana

Cada celda mide 480×270. Leer por filas de izquierda a derecha, sin separación. Reproducir a 10 FPS y detenerse al terminar.

| Archivo | Tamaño en px | Grilla y duración |
|---|---|---|
| transitions/descent.png | 2880×2160 | 6×8, 48 cuadros compartidos, 4,8 s. El fundido tramado ya está incluido. |
| transitions/sign_1.png | 1440×540 | 3×2, 6 cuadros, cartel de semana 1. |
| transitions/sign_2.png | 1440×540 | 3×2, 6 cuadros, cartel de semana 2. |
| transitions/week_1.png, transitions/week_2.png | 480×270 | Cuadros finales para salto de animación. |
| transitions/week_0.png | 480×270 | Plantilla sin número ni título. Centrar texto futuro en x=240 a partir de y=128. |

Concatenar el descenso y el cartel correspondiente. Mantener el sexto cuadro del cartel 1,4 s en total. La secuencia dura 6,7 s. El segundo cartel es un recurso visual, independiente de la disponibilidad de casos para esa semana.

## Reproducción y control

Desde la raíz, con Pillow y NumPy instalados, ejecutar en orden

```powershell
python -B tools/gen_ui_kit.py
python -B tools/gen_desk_art.py
```

El segundo generador verifica la paleta y el alfa de todos los PNG y compara cada fotograma de los GIF semanales con sus hojas. Las referencias en `preview/` incluyen `desk_pov.png`, `desk_demo.gif`, `descent.png`, `week_1.gif`, `week_2.gif` y ampliaciones nearest ×4. Para el descenso se amplía el fotograma 20 en vez de importar una textura de 11520×8640. No usar las maquetas como fondos del juego.

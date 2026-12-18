# Manifiesto de Sprites y Animaciones — **Subsuelo B (`v0.2.0-alpha`)**

> **Contrato oficial de rutas y dimensiones entre Fase 2 (ChatGPT — Arte) y Fase 3 (Antigravity — Integración Godot 4.8).**
> **Reglas estrictas obligatorias:** ver [AGENTS.md](../AGENTS.md), [docs/art_style.md](art_style.md) y [docs/palette.json](palette.json).
> - Resolución lógica base: **`480×270`** px (`16:9`, escala entera `×4` a 1080p).
> - Paleta única: **100% Endesga 32** (32 HEX exactos, prohibido `#000000` puro).
> - **Cero mixels**, **cero antialiasing**, **alpha binario estricto (`0` o `255`)**, iluminación consistente **arriba-izquierda**.
> - Guardar borradores crudos en `assets/raw/` y procesar cualquier lámina externa con `tools/pixel_pipeline.py` hacia `assets/sprites/`.

---

## 1. Escenario POV del Escritorio (`assets/sprites/desk/`)

| Archivo | Dimensiones | Frames / Layout | Descripción |
|---|---|---|---|
| `assets/sprites/desk/desk_pov_bg.png` | `480×270` | 1 frame | Vista en primera persona (POV) mirando tu escritorio de madera oscura en perspectiva, muro húmedo del Subsuelo B al fondo, ventanilla/montacargas de entrega arriba-izquierda y sombra perimetral sombría. |
| `assets/sprites/desk/lamp_sheet.png` | `192×48` | 4 frames (`48×48` c/u, horizontal, 4 FPS) | Lámpara industrial colgante arriba-centro con leve oscilación y variación de brillo cálido tungsteno. |
| `assets/sprites/desk/stamp_tray.png` | `128×40` | 1 frame | Bandeja de madera/metal en la esquina inferior derecha de la mesa donde descansan los 3 sellos físicos y almohadillas de tinta. |
| `assets/sprites/desk/archive_box_closed.png` | `64×48` | 1 frame | Caja de cartón numerada del Archivo Único cerrada (para el montacargas). |

---

## 2. Objetos Físicos Arrastrables de la Mesa (`assets/sprites/props/`)

*(Los 4 primeros ya fueron generados como base por `tools/gen_ui_kit.py` — pueden refinarse manteniendo sus dimensiones exactas).*

| Archivo | Dimensiones | Frames / Layout | Descripción |
|---|---|---|---|
| `assets/sprites/props/stamp_exhibit.png` | `32×32` | 1 frame (reposo) | Sello físico de madera/goma con base verde archivo (**EXHIBIR**). |
| `assets/sprites/props/stamp_exhibit_pressed.png` | `32×32` | 1 frame (presionado) | Variante del sello **EXHIBIR** bajado/apretado al estampar. |
| `assets/sprites/props/stamp_reserve.png` | `32×32` | 1 frame (reposo) | Sello físico con base azul acero (**RESERVA SECRETA**). |
| `assets/sprites/props/stamp_reserve_pressed.png` | `32×32` | 1 frame (presionado) | Variante presionada del sello **RESERVA SECRETA**. |
| `assets/sprites/props/stamp_destroy.png` | `32×32` | 1 frame (reposo) | Sello físico con base carmesí (**DESTRUIR**). |
| `assets/sprites/props/stamp_destroy_pressed.png` | `32×32` | 1 frame (presionado) | Variante presionada del sello **DESTRUIR**. |
| `assets/sprites/props/ink_mark_exhibit.png` | `56×20` | 1 frame | Marca de tinta pixel art `EXHIBIR` (transparente, tinta verde desgastada) que queda impresa sobre el papel. |
| `assets/sprites/props/ink_mark_reserve.png` | `56×20` | 1 frame | Marca de tinta pixel art `RESERVA` (azul acero desgastado). |
| `assets/sprites/props/ink_mark_destroy.png` | `56×20` | 1 frame | Marca de tinta pixel art `DESTRUIR` (carmesí desgastado). |
| `assets/sprites/props/notebook_closed.png` | `40×48` | 1 frame | Libreta/Manual física de cuero del archivista cerrada sobre la mesa. |
| `assets/sprites/props/notebook_open.png` | `184×148` | 1 frame | Libreta/Manual abierta con doble página envejecida, anillado/costura central y pestañas laterales visibles. |
| `assets/sprites/props/doc_folder_small.png` | `48×60` | 1 frame | Expediente/carpeta en vista normal sobre la mesa antes de acercarlo para leer. |
| `assets/sprites/props/doc_sheet_open.png` | `220×196` | 1 frame | Hoja/expediente en vista de lectura cercana (papel amarillento/manila con textura sutil y borde desgastado). |
| `assets/sprites/props/bribe_envelope.png` | `52×36` | 1 frame | Sobre reservado con lacre rojo y billetes/créditos asomando levemente por el borde. |

---

## 3. Retratos de Visitantes y Fotos Históricas (`assets/sprites/portraits/` y `assets/sprites/photos/`)

*(Pixel art de resolución media con sombreado direccional, volumen y profundidad — **prohibido** figuras geométricas planas).*

| Archivo | Dimensiones | Frames | Descripción |
|---|---|---|---|
| `assets/sprites/portraits/visitor_chute.png` | `64×56` | 1 frame | Interior del montacargas metálico con caja húmeda recién caída. |
| `assets/sprites/portraits/visitor_lindqvist.png` | `64×56` | 1 frame | **Comisaria Clara Lindqvist:** tecnócrata fría, lentes finos, cuello alto gris pizarra, expresión severa. |
| `assets/sprites/portraits/visitor_elite.png` | `64×56` | 1 frame | **Emisario de Vance-Keller:** abrigo oscuro elegante, prendedor dorado de 5 Anillos, gesto calculador. |
| `assets/sprites/portraits/visitor_navarro.png` | `64×56` | 1 frame | **Lía Navarro (Memoria Viva):** pañuelo anti-smog, boina/abrigo gastado de Módulo Periférico, mirada decidida. |
| `assets/sprites/photos/photo_cuenca_front.png` | `136×76` | 1 frame | **Foto rota (w1_c03):** foto sepia dithered con esquina izquierda rasgada; represa hídrica, brindis de élites y desalojo de obreros con mascarillas detrás de una valla. |
| `assets/sprites/photos/photo_cuenca_back.png` | `136×76` | 1 frame | Reverso de papel fotográfico envejecido con mancha de humedad (el texto y sello se superponen en Godot). |
| `assets/sprites/photos/photo_w2_front.png` | `136×76` | 1 frame | **Foto rota Semana 2:** fotografía sepia con esquina rasgada para el caso fotográfico de Semana 2 (ver `data/cases/week2_cases.json`). |

---

## 4. Transición Semanal Animada (`assets/sprites/transitions/`)

| Archivo | Dimensiones | Frames / Layout | Descripción |
|---|---|---|---|
| `assets/sprites/transitions/stairs_sheet.png` | `1920×135` *(o `240×135` × 8 frames)* | 8 frames (`240×135` c/u, horizontal, 6 FPS) | **Sombra de un trabajador bajando la escalera de hormigón hacia el Subsuelo B** bajo un único foco parpadeante, dejando espacio limpio abajo/centro para el título `SEMANA 1` / `SEMANA 2`. |

---

## 5. Cinemáticas Breves del Prólogo (`assets/sprites/prologue/`)

*(4 a 5 escenas `480×270` en pixel art trabajado; opcionalmente 2 frames por escena en spritesheet `960×270` a 2–3 FPS para micro-animación de agua/smog/foco).*

| Archivo | Dimensiones | Frames | Descripción narrativa (`data/prologue.json`) |
|---|---|---|---|
| `assets/sprites/prologue/scene_01_water_crisis.png` | `480×270` | 1 (o `960×270` 2 frames) | **2042–2062 Crisis Hídrica y Fin de la IA:** embalse seco, servidores/centros de datos apagándose definitivamente mientras la gente hace fila por agua. |
| `assets/sprites/prologue/scene_02_unification_rosy.png` | `480×270` | 1 (o `960×270` 2 frames) | **2068 Propaganda "Color de Rosas":** afiche luminoso y optimista de la Mancomunidad Humana, emblema de 5 Anillos brillante y cielos dorados prometiendo igualdad total. |
| `assets/sprites/prologue/scene_03_proletarian_offer.png` | `480×270` | 1 (o `960×270` 2 frames) | **Realidad del Módulo 9B:** calle gris con smog y torres periféricas contrastando con las lejanas Zonas Claras iluminadas; un conocido te entrega la carta de entrada al Archivo. |
| `assets/sprites/prologue/scene_04_nobody_power.png` | `480×270` | 1 (o `960×270` 2 frames) | **Un Don Nadie con el Pasado en las Manos:** silueta pequeña rodeada de torres gigantes de cajas de archivo que proyectan sombras sobre toda la ciudad. |
| `assets/sprites/prologue/scene_05_cut_to_basement.png` | `480×270` | 1 (o `960×270` 2 frames) | **Corte seco al Subsuelo B:** habitación cerrada de hormigón, un solo foquito prendiéndose sobre la mesa de madera vacía. |

---

## 6. UI 9-Slice y Botones (`assets/sprites/ui/`)

*(Ya generados en base por `tools/gen_ui_kit.py` — respetar dimensiones si se pulen).*
- `assets/sprites/ui/dialog_9slice.png` (`48×48`)
- `assets/sprites/ui/status_bar_bg.png` (`64×12`) & `assets/sprites/ui/status_bar_fill.png` (`60×8`)
- `assets/sprites/ui/btn_normal.png` (`96×24`) & `assets/sprites/ui/btn_hover.png` (`96×24`)

---

## Regla de Entrega (Handoff de ChatGPT → Antigravity)
Al finalizar, no tocar `scripts/` ni `scenes/`. Dejar un archivo `docs/HANDOFF_ART_TO_GODOT.md` listando cada PNG creado, sus dimensiones exactas, si alguna escena del Prólogo usa 2 frames (`960×270`) y confirmar que todos pasaron validación de **100% Endesga 32 + alpha binario**.

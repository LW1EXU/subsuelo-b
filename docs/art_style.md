# Guía de Estilo Visual y Pipeline Pixel-Art — *Proyecto Archivo*

> **Fuente Única de Verdad (Art Bible)** · Licencia MIT  
> **Paleta máquina-legible:** [`docs/palette.json`](./palette.json)  
> **Pipeline obligatorio:** [`tools/pixel_pipeline.py`](../tools/pixel_pipeline.py) · [`tools/gen_ui_kit.py`](../tools/gen_ui_kit.py)

---

## 1. Identidad Visual y Contexto del Juego

- **Género / Vibe:** Thriller narrativo táctil 2D de escritorio en primera persona (POV mirando la mesa del **Subsuelo B** del Archivo Único, año **2094**, Mancomunidad Humana). Estética pixel art sombría, burocrática y tangible inspirada en *Papers, Please*.
- **Atmósfera:** Contraste permanente entre el mundo húmedo, opresivo y analógico de los Módulos Periféricos / Subsuelo B (papel reciclado, chapa oxidada, madera de nogal gastada, tinta carbónica, luz cenital cálida de tungsteno) y la propaganda aséptica de las *Zonas Claras* (cerúleo artificial, plata fría, rosa "Color de Rosas").
- **Regla diegética de 2094:** Tras el Tratado de Desconexión Total (2062) no existen interfaces holográficas ni IA. Todo objeto sobre la mesa (sellos de goma, carpetas de cartón, libreta de cuero, sobres de soborno, periódicos, tubos neumáticos) es **físico, impreso y marcado a mano**.

---

## 2. Especificación Técnica Obligatoria (Godot 4.8)

| Parámetro | Valor Estricto | Notas Técnicas |
| :--- | :--- | :--- |
| **Motor** | Godot Engine 4.8 | Renderer `GL Compatibility`, 2D Pixel-Perfect, licencia MIT |
| **Resolución lógica base** | **`480 × 270` px** | Relación `16:9` · Escala entera exacta `×4` a `1920 × 1080` (y `×2` / `×3` nítida) |
| **Unidad de grilla base** | **`32 × 32` px** | Referencia modular para tiles, iconos de escritorio y sellos |
| **Escala de props / retratos** | `32×32`, `32×48`, `40×48`, `48×48`, `64×64` px | Siempre en **escala 1:1 estricta** sobre el lienzo `480×270` |
| **Filtrado de texturas** | `Nearest` (`default_texture_filter=0`) | Sin mipmaps, sin filtrado bilineal, sin suavizado |
| **Transparencia** | **Binaria estricta** | Solo `alpha = 0` o `alpha = 255` (cero píxeles semitransparentes) |
| **Paleta fija** | **Endesga 32** (exacta) | 32 colores canónicos, cero colores fuera de tabla |

### Estructura de Carpetas de Arte
- `assets/raw/` → Entradas crudas sin procesar (bocetos, escaneos, láminas externas o generadas con Nano Banana). **NUNCA** se referencian directamente desde escenas `.tscn`.
- `assets/sprites/ui/` → Elementos de interfaz 9-slice, botones y barras generados por código (`Pillow`) o procesados por `pixel_pipeline.py`.
- `assets/sprites/props/` → Objetos físicos de escritorio a escala 1:1 (sellos de goma, libreta, sobres, carpetas, lámpara).
- `assets/sprites/preview/` → Copias ampliadas `×4` (Nearest Neighbor) para inspección visual humana sin borrosidad.

---

## 3. Paleta Canónica Fija: Endesga 32

Todos los sprites, props, retratos, fondos y widgets de UI deben utilizar **exclusivamente** estos 32 valores HEX exactos (también definidos en [`docs/palette.json`](./palette.json)).

### 3.1 Sombras Profundas y Contornos (*Shadows & Sel-Out*)
| HEX | ID (`palette.json`) | Nombre | Uso en *Proyecto Archivo* |
| :--- | :--- | :--- | :--- |
| `#181425` | `abyssal_ink` | Tinta Abisal | Contorno oscuro principal (frío) y sombras profundas. **Reemplaza al `#000000`.** |
| `#262b44` | `midnight_slate` | Pizarra Nocturna | Fondo base de paneles UI, sombras interiores de chapa y marcos |
| `#3e2731` | `plum_umber` | Sombra Ciruela | Contorno oscuro cálido (sel-out) para madera, cuero, pieles, papel y sellos |

### 3.2 Maderas, Pieles, Papel y Sepia (*Woods, Skins & Archival Paper*)
| HEX | ID (`palette.json`) | Nombre | Uso en *Proyecto Archivo* |
| :--- | :--- | :--- | :--- |
| `#733e39` | `mahogany_shadow` | Caoba Oscura | Madera de escritorio en sombra, tapas de libreta de cuero, lomos |
| `#b86f50` | `walnut_mid` | Nogal Medio | Mangos de sellos de goma, mesa iluminada, tono medio de piel |
| `#c28569` | `cardboard_taupe` | Cartón de Archivo | Carpetas manila gastadas, cuero curtido, transiciones cálidas |
| `#e4a672` | `ochre_sand` | Arena Ocre | Bordes envejecidos de papel, piel clara cálida, reflejos en madera |
| `#e8b796` | `aged_parchment_mid` | Sepia Medio | Fotos de archivo recortadas, piel iluminada por lámpara |
| `#ead4aa` | `archival_paper` | Papel Reciclado | Base de actas, documentos oficiales, hojas de la libreta |
| `#be4a2f` | `rust_sienna` | Óxido Húmedo | Ladrillo húmedo del Subsuelo B, corrosión en chapa y tuberías |
| `#d77643` | `terracotta_light` | Terracota Lámpara | Ladrillo iluminado, cuero claro, desgaste oxidado bajo foco cálido |

### 3.3 Metales, Hormigón y Grises Pizarra (*Metals & Cool Slates*)
| HEX | ID (`palette.json`) | Nombre | Uso en *Proyecto Archivo* |
| :--- | :--- | :--- | :--- |
| `#3a4466` | `cabinet_indigo` | Acero Sombra | Archivadores en penumbra, cuerpo base de botones y marcos UI |
| `#5a6988` | `gunmetal_mid` | Chapa Pizarra | Chapa metálica media, hormigón de Módulos Periféricos, biseles |
| `#8b9bb4` | `steel_light` | Acero Claro | Bisel superior-izquierdo de marcos metálicos, remaches, texto secundario |
| `#c0cbdc` | `cold_silver` | Plata Fría | Brillo metálico, papel satinado de *Zonas Claras*, reflejos en acero |
| `#ffffff` | `specular_white` | Blanco Especular | Brillos especulares mínimos (1–2 px), reflejo de cristal y texto crítico |

### 3.4 Verdes de Archivo y Vegetación (*Archival Greens & Exhibit Ink*)
| HEX | ID (`palette.json`) | Nombre | Uso en *Proyecto Archivo* |
| :--- | :--- | :--- | :--- |
| `#193c3e` | `subsuelo_teal` | Petróleo Subsuelo | Humedad de muros, sombra fría del sello verde, fondo de medidores |
| `#265c42` | `pine_shadow` | Verde Archivo Oscuro | Sombra de goma del sello **EXHIBIR**, pantalla de lámpara verde |
| `#3e8948` | `exhibit_green` | Tinta Exhibir | Color principal del sello **EXHIBIR**, barras de salud / estabilidad |
| `#63c74d` | `verdant_highlight` | Verde Resalte | Resalte superior de tinta verde, indicador positivo activo |

### 3.5 Rojos Lacre, Carmesí y Violáceos (*Crimson, Wax Seal & Subversive*)
| HEX | ID (`palette.json`) | Nombre | Uso en *Proyecto Archivo* |
| :--- | :--- | :--- | :--- |
| `#a22633` | `wax_crimson` | Lacre Carmesí | Sombra del sello **DESTRUIR**, lacre de sobres de soborno |
| `#e43b44` | `destroy_vermilion` | Bermellón Destruir | Color principal del sello **DESTRUIR**, alertas de riesgo familiar |
| `#ff0044` | `alert_magenta` | Alerta Censura | Uso puntual: auditoría crítica, sello urgente o error grave |
| `#68386c` | `bruised_violet` | Violeta Penumbra | Sombras frías en telas, ojeras en retratos, tintes clandestinos |
| `#b55088` | `propaganda_rose` | Rosa Propaganda | Prólogo *"Color de Rosas"* y cintas de correspondencia patricia |
| `#f6757a` | `coral_flush` | Coral Cálido | Brillo en lacre rojo, rubor sutil en retratos, acento cálido de alerta |

### 3.6 Ámbar y Luz de Lámpara (*Amber, Brass & Tungsten*)
| HEX | ID (`palette.json`) | Nombre | Uso en *Proyecto Archivo* |
| :--- | :--- | :--- | :--- |
| `#f77622` | `lamp_ember` | Ámbar Brasa | Advertencia intermedia, reflejo cálido intenso, alerta de deuda |
| `#feae34` | `tungsten_amber` | Ámbar Tungsteno | Latón del escritorio, borde `hover` de botones, créditos limpios, señalador |
| `#fee761` | `lamp_highlight` | Foco Cenital | Filamento cenital, especular en latón, foco activo en UI |

### 3.7 Acentos Azules y Reserva (*Reserve Ink & Clear Zone Sky*)
| HEX | ID (`palette.json`) | Nombre | Uso en *Proyecto Archivo* |
| :--- | :--- | :--- | :--- |
| `#124e89` | `reserve_navy` | Azul Reserva | Color principal del sello **RESERVA SECRETA**, uniformes del Ministerio |
| `#0099db` | `clear_zone_blue` | Cerúleo Zona Clara | Brillo del sello **RESERVA**, propaganda de *Zonas Claras*, agua purificada |
| `#2ce8f5` | `glass_cyan` | Cian Vidrio | Reflejos puntuales en lentes, tubos neumáticos y cúpulas de cristal |

---

## 4. Reglas Estrictas Anti-IA Pixel Art

Toda pieza visual que entre al repositorio debe respetar **sin excepción** estas cinco leyes:

1. **CERO Mixels:** Todo sprite, prop, botón, sello, fuente, borde de UI y retrato debe compartir exactamente la misma grilla lógica 1:1 de `480×270`. Jamás mezclar un icono reescalado a `×1.5` con un fondo a `×1` ni rotar sprites pixel-art con ángulos arbitrarios fuera de la grilla.
2. **CERO Antialiasing y CERO Degradados Suaves:** Prohibido el suavizado de bordes, el *blur*, las sombras paralelas difusas o los gradientes continuos. Usar rampas planas de color y **dithering ordenado de Bayer `4×4`** únicamente cuando se requiera transición tonal (por ejemplo, cono de lámpara o papel manchado).
3. **Transparencia Binaria Estricta (`0` o `255`):** Cada píxel es 100% opaco (`alpha = 255`) o 100% transparente (`alpha = 0`). Nunca dejar halos semitransparentes provenientes de recortes automáticos o pinceles suaves.
4. **Iluminación Direccional Consistente (Arriba-Izquierda):** La fuente primaria es la lámpara cenital desplazada ligeramente hacia arriba-izquierda (y el respiradero superior del Subsuelo B).
   - Biseles iluminados en bordes **superior e izquierdo**.
   - Sombras proyectadas y biseles oscuros en bordes **inferior y derecho**.
5. **Outlines Oscuros con Color (*Sel-Out* / *Hue-Shifting*):**
   - Prohibido el negro puro `#000000` en sprites, marcos, sellos y props (reservado únicamente a vacíos absolutos fuera del tablero si fuese indispensable).
   - Usar `#181425` (frío) para metales, chapa, vidrio y marcos de UI.
   - Usar `#3e2731` (cálido) para madera, cuero, papel envejecido, pieles y sellos de goma.
   - Usar `#193c3e` o `#262b44` para zonas húmedas, sellos verdes/azules y bordes interiores suaves.

---

## 5. Guía de Prompts para Nano Banana / Arte Externo

Cuando se necesiten láminas narrativas (como el prólogo *"Color de Rosas"*), retratos base o ilustraciones conceptuales externas antes de convertirlas al juego:

1. **Preferencia por código primero:** Para UI, marcos 9-slice, botones, medidores, sellos simples, partículas y texturas de escritorio, preferir siempre generación procedural con Python (`Pillow`) o shaders `.gdshader`.
2. **Regla para arte externo / Nano Banana:**
   - Guardar el archivo original en `assets/raw/` (nunca en `assets/sprites/`).
   - Usar prompts diseñados para **siluetas limpias, bloques de color planos y alto contraste**, evitando estilos pictóricos borrosos o fotorrealistas que se rompen al reducir a 32–96 px.
3. **Plantilla de Prompt Recomendada (Nano Banana):**
   ```text
   [SUJETO: ej. worn wooden rubber stamp / austere 2094 archivist portrait / damp concrete desk corridor],
   retro low-res pixel art aesthetic inspired by Papers Please, crisp flat color blocks,
   strong bold silhouette, top-left tungsten lamp lighting, muted bureaucratic dystopian colors,
   NO gradients, NO soft glow, NO blur, NO antialiasing, solid flat magenta or single-color background for clean cutout,
   readable shapes at 48x48 pixel resolution
   ```
4. **Conversión Obligatoria por Pipeline:**
   ```powershell
   # Ejemplo: convertir un prop de assets/raw/ a 48 px de ancho con paleta Endesga 32 y preview x4
   python tools/pixel_pipeline.py `
     --input assets/raw/mi_prop.png `
     --output assets/sprites/props/mi_prop.png `
     --width 48 `
     --trim `
     --space lab `
     --dither none `
     --preview-scale 4

   # Ejemplo: lote completo de viñetas con Bayer dithering 4x4 (ej. prólogo 240x135)
   python tools/pixel_pipeline.py `
     --input assets/raw/prologo `
     --output assets/sprites/prologo `
     --width 240 `
     --height 135 `
     --dither bayer `
     --preview-scale 4
   ```
5. **Retoque manual obligado tras el pipeline:** Revisar siempre la copia `×4` en `preview/` para limpiar píxeles huérfanos (*orphans*), reforzar el contorno *sel-out* (`#181425` / `#3e2731`) y asegurar legibilidad a 1:1.

---

## 6. Checklist de QA Visual (Obligatorio por Asset)

Antes de aprobar cualquier PNG en `assets/sprites/`, verificar cada punto:

- [ ] **Paleta 100% Endesga 32:** Cero colores fuera de [`docs/palette.json`](./palette.json) y cero `#000000` en el sprite.
- [ ] **Alpha binario puro:** Todos los píxeles tienen `alpha == 0` o `alpha == 255`.
- [ ] **Resolución 1:1 correcta:** Dimensiones compatibles con el lienzo `480×270` y sin reescalados no enteros (cero mixels).
- [ ] **Luz arriba-izquierda coherente:** Reflejos en esquina superior-izquierda, sombras en inferior-derecha.
- [ ] **Contorno limpio (*sel-out*):** Sin dientes accidentales (*jaggies*) ni halos blancos/grises en los bordes.
- [ ] **Legibilidad en vista real y `×4`:** Reconocible al instante a tamaño nativo sobre el escritorio oscuro del Subsuelo B.
- [ ] **Licencia limpia (MIT / original):** Sin assets de terceros con licencias restrictivas ni archivos crudos olvidados fuera de `assets/raw/`.

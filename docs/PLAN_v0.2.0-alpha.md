# Plan de Producción — **Subsuelo B · `v0.2.0-alpha` ("Reforma del Escritorio POV, Prólogo & Relevo Gráfico con ChatGPT")**

> **Flujo por relevos aprobado.** Trabajamos por turnos ordenados sobre la misma carpeta del proyecto (sin ediciones simultáneas en conflicto): **Antigravity** construye arquitectura, lógica Godot 4.8, narrativa, QA y Git/GitHub; **ChatGPT** lidera la **Fase 2 (Gráficos, Sprites Pixel Art 480×270 y Animaciones)** respetando nuestra Biblia de Arte (**Endesga 32**).

---

## 0. Hito Previo Opcional — Publicación de `v0.1.0-alpha` en GitHub
- `v0.1.0-alpha` ("Ultra Mega Archi Beta") ya está commiteada y tagueada en Git local (`b24377b`).
- Apenas nos confirmen el **nombre del repositorio público** y hagamos el login seguro (`gh auth login --web`), subimos `main`, el tag `v0.1.0-alpha` y creamos el primer **GitHub Release** descargable como registro histórico del arranque del proyecto.

---

## 1. Cambios Estructurales de `v0.2.0-alpha` (Feedback del Playtest)

| Hallazgo en `v0.1.0-alpha` | Solución integral en `v0.2.0-alpha` |
|---|---|
| Sin historia inicial ni contexto | **Prólogo obligatorio** al arrancar (Crisis Hídrica → disolución de la IA → Mancomunidad "color de rosas" → entrada de rebote al Subsuelo B → corte seco al sótano). |
| Cambios bruscos sin animaciones | **Transiciones animadas** en pixel art: sombra bajando la escalera hacia el sótano → cartel `SEMANA 1`, más fundidos y micro-animaciones en la mesa. |
| La Lupa regalaba las respuestas | **Eliminación total de la Lupa.** Deducción 100% por lectura y contraste manual contra el **Manual/Libreta** (fechas de tratados, pactos, sellos y firmas). |
| Interfaz genérica tipo panel web | **POV en primera persona mirando la mesa** a **`480×270` pixel-perfect** (escala ×4 a 1080p, paleta fija **Endesga 32**, cero mixels, cero antialiasing, alpha binario). |
| Paneles fijos y sellos como botones | **Objetos físicos independientes y arrastrables sobre la mesa:** Documento (con zoom de lectura al tocarlo, paginación y volteo), **Libreta/Manual físico** movible al lado del papel, Sobre de Coima y **3 Sellos de goma físicos** que agarrás y bajás sobre el papel para estampar. |

---

## 2. Fases de Ejecución por Relevos (`Antigravity ↔ ChatGPT`)

### FASE 1 — **Antigravity** *(Infraestructura de Arte + Base Técnica POV en Godot 4.8)*
1. **Infraestructura de Arte (✅ YA COMPLETADA Y VERIFICADA):**
   - `docs/art_style.md` + `docs/palette.json` (32 colores Endesga 32).
   - `tools/pixel_pipeline.py` + `tools/requirements.txt` (CIE-LAB, Bayer 4×4, alpha binario, preview `×4`).
   - `tools/gen_ui_kit.py` (9 sprites iniciales + 9 previews `×4` verificados al 100% Endesga 32).
   - `AGENTS.md` (regla persistente de arte).
2. **Arquitectura `v0.2.0-alpha` en Godot 4.8 (al aprobar este plan):**
   - Migrar `project.godot` a **`480×270`** (`viewport` + escalado entero pixel-perfect, `default_texture_filter=0`).
   - **Eliminar la Lupa** por completo y enriquecer `data/manual.json` con fechas exactas de tratados, pactos, códigos y sellos.
   - Construir `PrologueScene.tscn`, `WeekTransition.tscn` y `DeskScene.tscn` (POV mirando la mesa con objetos físicos arrastrables: Documento con zoom de lectura, Libreta/Manual física, Sobre de Coima y 3 Sellos físicos que estampan al soltarlos/bajarlos sobre el papel).
   - Publicar **`docs/SPRITE_MANIFEST.md`** con las rutas, dimensiones exactas y frames que esperan las escenas para el relevo a ChatGPT.
   - Redactar guión definitivo del **Prólogo** y sumar **Semana 2** conectada a Semana 1.

---

### FASE 2 — **ChatGPT** *(Dirección Gráfica, Sprites Pixel Art 480×270 y Animaciones)*
- ChatGPT lee directamente de la carpeta: `AGENTS.md`, `docs/art_style.md`, `docs/palette.json`, `docs/NARRATIVE_BIBLE.md`, `docs/SPRITE_MANIFEST.md` y `tools/pixel_pipeline.py`.
- Produce todos los sprites y animaciones pixel art finales en `assets/sprites/` (100% Endesga 32, cero mixels, alpha binario 0/255, luz arriba-izquierda):
  1. Fondo POV de la mesa del Subsuelo B (`480×270`) + lámpara cenital animada.
  2. Props físicos 1:1 (documentos, foto rota anverso/reverso, sobre lacrado, libreta cerrada/abierta, los 3 sellos físicos en reposo/presionado + marcas de tinta).
  3. Retratos sombreados de resolución media de los visitantes (Semana 1 y 2).
  4. Spritesheet animado de la **sombra bajando la escalera** (`WeekTransition`).
  5. Cinemáticas breves del **Prólogo** (`480×270`, 4–5 escenas cortas).
- Al finalizar, ChatGPT crea `docs/HANDOFF_ART_TO_GODOT.md` y entrega el **Prompt de Relevo de vuelta para Antigravity**.

---

### FASE 3 — **Antigravity** *(Integración Final en Godot 4.8, QA y Release `v0.2.0-alpha`)*
1. Auditoría automática de todos los PNGs de ChatGPT contra `docs/palette.json` (100% Endesga 32 + alpha binario + dimensiones).
2. Integración en Godot 4.8 (`AnimatedSprite2D`, offsets de sellos/libreta y transiciones).
3. QA headless (`qa-reviewer` en Flash): `EXIT=0`, 0 errores, 0 warnings, 0 fugas + auditoría MIT.
4. Commit, tag **`v0.2.0-alpha`** y publicación de **GitHub Release**.

---

## 3. Prompt de Relevo Listo para Enviar a ChatGPT (Fase 2)

```text
Actuás como Director de Arte Pixel Art y Technical Artist de "Proyecto Archivo" (juego 2D narrativo de escritorio en Godot 4.8, licencia 100% libre MIT, estética sombría estilo Papers, Please ambientado en la Mancomunidad Humana de 2094).

Estamos trabajando por relevos con Antigravity (que se encarga de Godot 4.8, lógica GDScript, narrativa y QA). A vos te toca liderar la FASE 2: GRÁFICOS, SPRITES PIXEL ART Y ANIMACIONES.

ANTES DE CREAR O MODIFICAR NINGÚN ARCHIVO, leé obligatoriamente en la carpeta del proyecto:
1. AGENTS.md (reglas obligatorias de arte)
2. docs/art_style.md y docs/palette.json (Biblia de Arte estricta: resolución lógica 480x270, grilla 32x32, paleta fija Endesga 32, cero mixels, cero antialiasing, alpha binario 0/255, luz consistente arriba-izquierda y outlines con color/sel-out)
3. docs/NARRATIVE_BIBLE.md (contexto: crisis hídrica, fin de la IA, hegemonía cultural Zonas Claras vs Módulos Periféricos, protagonista proletario don nadie)
4. docs/SPRITE_MANIFEST.md (listado exacto de rutas, tamaños en píxeles y frames que esperan las escenas de Godot 4.8)
5. tools/pixel_pipeline.py y tools/gen_ui_kit.py (usá generación procedural en Python/Pillow siempre que convenga; si generás alguna lámina externa, guardala en assets/raw/ y pasala SIEMPRE por tools/pixel_pipeline.py hacia assets/sprites/).

TU ENTREGA PARA FASE 2:
1. Reemplazar/generar todos los sprites definidos en docs/SPRITE_MANIFEST.md dentro de assets/sprites/:
   - Fondo POV mirando la mesa del Subsuelo B (480x270) con profundidad, sombreado y lámpara cenital animada.
   - Objetos físicos independientes de la mesa (escala 1:1): documento cerrado/abierto, foto rota de la cuenca (anverso y reverso), sobre lacrado de coima, Libreta/Manual física (cerrada y abierta), los 3 sellos físicos de madera/goma (EXHIBIR, RESERVA, DESTRUIR en reposo y presionado) y marcas de tinta.
   - Retratos en pixel art de resolución media con sombreado y volumen (NO cuadrados planos) para los visitantes de Semana 1 y 2.
   - Spritesheet de transición semanal: sombra de una persona bajando la escalera hacia el subsuelo.
   - Cinemáticas breves del Prólogo (4-5 escenas 480x270 de baja/media resolución pixel art, limpias y expresivas): crisis hídrica y apagado de IA -> propaganda "color de rosas" de la Mancomunidad -> barrio proletario -> bajada al Subsuelo B.
2. Verificar que el 100% de los PNGs en assets/sprites/ usen exclusivamente los 32 colores de docs/palette.json y alpha estrictamente binario (0 o 255).
3. NO modifiques scripts GDScript ni la lógica del juego (solo assets/raw/, assets/sprites/ y scripts generadores en tools/).
4. AL TERMINAR: creá docs/HANDOFF_ART_TO_GODOT.md y devolveme en tu respuesta un "Prompt de Relevo para Antigravity" con la lista exacta de archivos creados, dimensiones, cantidad de frames/FPS de cada animación y cualquier detalle visual que Antigravity deba conectar en Fase 3.
```

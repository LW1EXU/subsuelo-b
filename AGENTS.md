# Reglas Persistentes del Repositorio — *Subsuelo B*

> **Motor:** Godot Engine 4.8 (`GL Compatibility`, 2D Pixel-Perfect, licencia MIT)  
> **Resolución lógica base:** `480 × 270` px (escala entera `×4` a 1080p, `16:9`, grilla base `32 × 32` px)  
> **Paleta canónica única:** **Endesga 32** ([`docs/palette.json`](./docs/palette.json))

---

## Regla Obligatoria de Arte y UI

> **Antes de generar, modificar o sugerir cualquier asset gráfico, UI, shader o sprite, leer obligatoriamente `docs/art_style.md`. Preferir generación procedural por código (`Pillow`/shaders) para UI, íconos y partículas; si se usa una imagen externa (incluyendo láminas generadas por IA como Nano Banana), pasarla siempre por `tools/pixel_pipeline.py`.**

---

## Flujo de Trabajo Técnico Obligatorio

1. **Fuente única de verdad:**
   - Leer [`docs/art_style.md`](./docs/art_style.md) para reglas de iluminación (arriba-izquierda), contornos *sel-out* (prohibido `#000000` puro salvo vacíos absolutos), transparencia binaria (`0` o `255`) y cero mixels.
   - Leer colores únicamente desde [`docs/palette.json`](./docs/palette.json).
2. **UI y props por código (`Pillow` / `.gdshader`):**
   - Regenerar el kit base de UI y props de escritorio con:
     ```powershell
     python tools/gen_ui_kit.py
     ```
3. **Arte externo / Nano Banana / conceptos:**
   - Guardar siempre el archivo fuente en `assets/raw/` (jamás referenciarlo directo en escenas `.tscn`).
   - Procesar obligatoriamente hacia `assets/sprites/` con `tools/pixel_pipeline.py`:
     ```powershell
     python tools/pixel_pipeline.py --input assets/raw/<archivo.png> --output assets/sprites/<destino.png> --width <px> --trim --space lab --preview-scale 4
     ```
4. **Verificación previa a commit:**
   - Todo PNG en `assets/sprites/` debe usar **100% colores de Endesga 32** y **alpha binario estricto (`0` o `255`)**.
   - Revisar la copia `×4` Nearest Neighbor en `assets/sprites/preview/` antes de aprobar el asset.
   - Mantener licencia **MIT** limpia en todo el código y assets del proyecto.

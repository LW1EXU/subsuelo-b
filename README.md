# Subsuelo B

Juego narrativo 2D de escritorio en español construido con **Godot Engine 4.8** bajo licencia **100% código abierto (MIT)**.

> **Año 2094 · Año 26 de la Mancomunidad Humana.**
> Tras la Crisis Hídrica y la disolución global de las inteligencias artificiales, todas las fronteras fueron abolidas y los museos regionales cerrados. Sos un trabajador común —un don nadie— en el **Subsuelo B** del Archivo Único. Tus sellos deciden qué próceres sobreviven, qué falsificaciones humanas se destruyen y si aceptás las coimas de las clases pudientes para sostener a tu familia en el Módulo 9B.

---

## Versión actual: `v0.1.0-alpha` ("Ultra Mega Archi Beta")

- **Motor:** Godot Engine 4.8 (`GL Compatibility`, 2D Pixel-Perfect).
- **Licencia:** Código fuente, shaders y herramientas bajo [MIT](LICENSE); audio 100% procedimental y arte propio bajo paleta libre **Endesga 32**.
- **Incluido en `v0.1.0-alpha`:**
  - Escena de escritorio 2D sombría con lámpara cenital (`assets/shaders/desk_atmosphere.gdshader`) y arte pixelado procedural (`PixelArtGen.gd`).
  - Manual de Verificación (`data/manual.json`), base de 8 figuras históricas interconectadas (`data/figures.json`) y 5 expedientes jugables de Semana 1 (`data/cases/week1_cases.json`).
  - Documentos arrastrables, multipágina y foto reversible (`DocumentCard.gd`), **Libreta de Apuntes**, **Boletín Planetario en Vivo**, **Semanario de Doble Voz** (*Zonas Claras* vs. *Módulos Periféricos*) y **desclasificación retroactiva** desde el Archivo.
  - Liquidación semanal fija, sobornos de la élite y supervivencia familiar (Elena, Tomás y Doña Marta).
  - Infraestructura pixel art `480×270` (**Endesga 32**) lista para `v0.2.0-alpha`: `docs/art_style.md`, `docs/palette.json`, `tools/pixel_pipeline.py`, `tools/gen_ui_kit.py` y primeros sprites 1:1 en `assets/sprites/`.

---

## Cómo ejecutarlo en local

1. Instalá **Godot Engine 4.8** (Standard).
2. Cloná o descargá el código fuente de este repositorio (o desde [Releases](../../releases)).
3. Abrí `project.godot` en Godot 4.8 y presioná **F5** *(o corré `godot --path .`)*.

## Pipeline de Arte (`480×270` · Endesga 32)

```powershell
pip install -r tools/requirements.txt
python tools/gen_ui_kit.py
python tools/pixel_pipeline.py --input assets/raw/<archivo.png> --output assets/sprites/<destino.png> --width 48 --trim --preview-scale 4
```

Ver [docs/art_style.md](docs/art_style.md), [docs/NARRATIVE_BIBLE.md](docs/NARRATIVE_BIBLE.md), [docs/PLAN_v0.2.0-alpha.md](docs/PLAN_v0.2.0-alpha.md) y [CHANGELOG.md](CHANGELOG.md).

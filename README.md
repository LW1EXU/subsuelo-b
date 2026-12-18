# Subsuelo B

Juego narrativo 2D de escritorio en español construido con **Godot Engine 4.8** bajo licencia **100% código abierto (MIT)**.

> **Año 2094 · Año 26 de la Mancomunidad Humana.**
> Tras la Crisis Hídrica y el Tratado de Desconexión Total de 2062 que disolvió toda inteligencia artificial, cada acta, sello y mentira se escribe a mano humana. Sos un trabajador común —un don nadie— en el **Subsuelo B** del Archivo Único. Tus sellos físicos deciden qué próceres sobreviven, qué falsificaciones se queman y si aceptás las coimas de las clases pudientes para sostener a tu familia en el Módulo 9B.

---

## Versión actual: `v0.2.0-alpha` ("Reforma POV 480×270, Cinemática «La última gota», Objetos Físicos & Semana 2")

- **Motor:** Godot Engine 4.8 (`GL Compatibility`, viewport lógico `480×270`, escalado entero `integer`, filtro `Nearest`).
- **Licencia:** 100% código abierto — código GDScript, escenas, shaders y herramientas Python bajo [MIT](LICENSE); audio 100% original/procedimental y arte propio bajo paleta libre **Endesga 32**.
- **Incluido en `v0.2.0-alpha`:**
  - **Cinemática de prólogo «La última gota» (`PrologueScene.gd`):** película pixel art original de 2 minutos (`1200` cuadros en `20` hojas `shot_01.png`..`shot_20.png` + `prologue.wav`) con streaming de ventana de 2 hojas en RAM, botón `SALTAR [ESC]` y respaldo de 5 diapositivas (`data/prologue.json`).
  - **Transición animada de descenso (`WeekTransition.gd`):** bajada por la escalera del Subsuelo B (`48` cuadros + carteles animados de `SEMANA 1` y `SEMANA 2`).
  - **Escritorio POV `480×270` (`DeskScene.gd`):** mesa en primera persona sin shader destructivo encima, lámpara cenital animada, ventanilla de recepción con retratos y **cero lupa / cero pistas automáticas**.
  - **Objetos físicos independientes y arrastrables:**
    - Expedientes físicos con vista compacta y zoom de lectura multipágina, fotos reversibles y marca de tinta (`DocumentCard.gd`).
    - Manual y Libreta física de 3 estados con 6 pestañas (`REGLAS`, `PACTOS`, `CRONO`, `SELLOS`, `NOTAS`, `ARCHIVO`), sección `treaties_and_codes` (`data/manual.json`), base simétrica de **10 figuras históricas** (`data/figures.json`) y **desclasificación retroactiva** (`DeskNotebook.gd`).
    - Sobre lacrado de coima (`BribeEnvelope.gd`) y **3 sellos físicos de goma** (`PhysicalStamp.gd`) que se agarran y estampan sobre el papel.
  - **Campaña completa de 2 semanas:** Semana 1 (`data/cases/week1_cases.json`) y Semana 2 (`data/cases/week2_cases.json`) con **Gaceta de Apertura**, **Boletín en Vivo**, **Semanario de Doble Voz** (*Zonas Claras* vs. *Módulos Periféricos*), **Liquidación y Hogar** (Elena, Tomás y Doña Marta), **Epílogo** y guardado local (`user://archivo_save_v02.json`).
  - **Audio foley procedimental (`AudioFoley.gd`):** síntesis en tiempo real con `AudioStreamGenerator` libre de derechos.

---

## Cómo ejecutarlo en local

1. Instalá **Godot Engine 4.8** (Standard).
2. Cloná o descargá el código fuente de este repositorio (o desde [Releases](../../releases)).
3. Abrí `project.godot` en Godot 4.8 y presioná **F5** *(o ejecutá `Godot_v4.8-stable_win64_console.exe --path .`)* para iniciar desde `scenes/Main.tscn`.
   - *(Opcional en Windows)*: `tools/SubsueloB.cmd` importa recursos y abre la portada alternativa `tools/Portada.tscn`.

## Pipeline de Arte (`480×270` · Endesga 32)

```powershell
pip install -r tools/requirements.txt
python -B tools/gen_ui_kit.py
python -B tools/gen_desk_art.py
python -B tools/gen_backgrounds.py
python -B tools/gen_prologue.py
python -B tools/gen_title.py
python tools/pixel_pipeline.py --input assets/raw/<archivo.png> --output assets/sprites/<destino.png> --width 48 --trim --preview-scale 4
```

Ver [docs/art_style.md](docs/art_style.md), [docs/NARRATIVE_BIBLE.md](docs/NARRATIVE_BIBLE.md), [docs/SPRITE_MANIFEST.md](docs/SPRITE_MANIFEST.md), [docs/HANDOFF_ART_TO_GODOT.md](docs/HANDOFF_ART_TO_GODOT.md) y [CHANGELOG.md](CHANGELOG.md).

# Changelog

Todos los cambios relevantes del proyecto se documentan aquí siguiendo [Semantic Versioning](https://semver.org/).

## [0.2.0-alpha] - 2026-12-18 — **Reforma POV 480×270, Cinemática «La última gota», Objetos Físicos & Semana 2**
### Agregado
- **Cinemática de apertura «La última gota» (`PrologueScene.tscn` / `PrologueScene.gd`):**
  - Película animada de 2 minutos en pixel art (`1200` cuadros a `10 FPS`, `20` hojas `shot_01.png`..`shot_20.png` de `2880×2700` con grilla `6×10` de `480×270`, índice `assets/sprites/prologue/film/timeline.json`) sincronizada con pista de audio original `prologue.wav` (PCM 16 bits, 24 kHz) y ventana deslizante de 2 hojas en memoria.
  - Botón discreto `SALTAR [ESC]` y modo respaldo automático de 5 diapositivas (`data/prologue.json`).
- **Transición animada semanal (`WeekTransition.tscn` / `WeekTransition.gd`):**
  - Descenso por la escalera hacia el Subsuelo B (`transitions/descent.png`, `48` cuadros `6×8` a `10 FPS`) concatenado con carteles animados de `SEMANA 1` y `SEMANA 2` (`transitions/sign_1.png`, `sign_2.png`) más pasos y portazo metálico procedimentales (`AudioFoley.gd`).
- **Escritorio POV `480×270` y Objetos Físicos Independientes (`DeskScene.gd`):**
  - Fondo POV dedicado (`assets/sprites/desk/desk_pov_bg.png`), lámpara cenital animada (`desk/lamp.png`), ventanilla de recepción diegética en `(51, 15)` con globo plegable, HUD superior (`480×16`) y teletipo inferior en vivo (`480×14`).
  - **Documento físico (`DocumentCard.gd`):** hoja compacta en mesa (`123×154` con `props/document_open.png`) y vista ampliada de lectura (`228×196`), paginación, volteo anverso/reverso para fotografías (`props/photo_front.png`, `props/photo_back.png`) y marca de tinta física (`props/ink_*.png`).
  - **Manual y Libreta física (`DeskNotebook.gd`):** prop movible con 3 estados (cerrada `40×48`, doble página rápida en mesa `146×112` y carpeta ampliada de 6 pestañas `214×178`: `REGLAS`, `PACTOS`, `CRONO`, `SELLOS`, `NOTAS`, `ARCHIVO`).
  - **Sobre de Coima (`BribeEnvelope.gd`) y 3 Sellos Físicos (`PhysicalStamp.gd`):** sellos de goma arrastrables (`EXHIBIR`, `RESERVA`, `DESTRUIR`) desde la bandeja derecha; soltar fuera del papel cancela limpiamente sin dictamen y soltar sobre el papel presiona el sello `0,3 s`, imprime tinta y emite boleta de auditoría.
- **Semana 2 completa y Lore ampliado:**
  - `data/cases/week2_cases.json` (5 expedientes encadenados narrativamente con las decisiones y figuras de Semana 1, hasta el clímax `w2_c05_climax_vance_koss`).
  - `data/manual.json` ampliado con la sección `treaties_and_codes` (7 tratados, prefijos `REG-`/`JHA-`/`MH-`/`AU-`, fechas exactas y defunciones clave).
  - `data/figures.json` ampliado a **10 figuras históricas** con grafo de vínculos 100% simétrico (`rosaura_mendez`, `amara_okafor`, `maximo_vance_keller`, `clara_lindqvist`, `tomas_herrera`, `lia_navarro`, `adrian_solis`, `mateo_brizuela`, `hector_castro`, `valeria_koss`).
  - Flujo completo de 2 semanas en `Main.gd`: Título → Prólogo → Transición → Gaceta de Apertura → Turno en Mesa → Semanario de Doble Voz → Liquidación y Hogar → Epílogo, con guardado/reanudación en `user://archivo_save_v02.json`.
- **Arte y herramientas pixel-perfect (`tools/`):** `gen_desk_art.py`, `gen_backgrounds.py`, `gen_prologue.py`, `gen_title.py`, `win_mp4.py`, `Portada.tscn` / `Portada.gd` y `SubsueloB.cmd`, con 62 sprites finales verificados al 100% en **Endesga 32** y alpha binario (`0` o `255`).

### Cambiado
- **Resolución lógica migrada a `480×270`** (`viewport`, aspecto `keep`, escalado `integer` ×4 a 1080p, `default_texture_filter=0`) en `project.godot`.
- **Eliminación total de la Lupa y pistas automáticas:** suprimidos el escáner/lupa y toda revelación automática de anomalías en `DeskScene.gd` y `DocumentCard.gd`; la deducción pasa a ser 100% lectura directa y cruce manual contra el Manual y la Libreta.
- **Sin shader destructivo sobre el escritorio POV:** retirado el overlay `desk_atmosphere.gdshader` de la mesa para preservar intactos los 32 colores exactos de Endesga 32 y la iluminación dibujada en los sprites.

## [0.1.0-alpha] - 2026-12-18 — **Subsuelo B** ("Ultra Mega Archi Beta")
### Agregado
- Nombre oficial del proyecto: **Subsuelo B** (repositorio público MIT).
- Estructura base 100% open-source (MIT) en **Godot Engine 4.8**.
- Biblia Narrativa completa (`docs/NARRATIVE_BIBLE.md`): Mancomunidad Humana (2094), disolución de la IA tras la Crisis Hídrica, Zonas Claras vs. Módulos Periféricos y hegemonía cultural.
- Autoloads principales: `GameState.gd` (estado ético, economía semanal, coimas, familia, libreta y archivo histórico), `CaseDeck.gd` (banco modular JSON sin repeticiones + grafo de personajes cruzados + desclasificación retroactiva) y `AudioFoley.gd` (foley y ambiente 100% procedimental libre de derechos).
- Interfaz 2D sombría de escritorio (`DeskScene.tscn`), documento interactivo arrastrable/volteable/multipágina (`DocumentCard.gd`), Manual de Verificación, Libreta de Apuntes y 3 sellos (`EXHIBIR`, `DESTRUIR`, `RESERVA SECRETA`).
- Semana 1 completa jugable con Boletín en Vivo, Semanario Planetario de doble voz (*Zonas Claras* vs. *Módulos Periféricos*) y pantalla de Liquidación y Hogar.
- Infraestructura de Arte Pixel Art `480×270` (**Endesga 32**): `docs/art_style.md`, `docs/palette.json`, `tools/pixel_pipeline.py`, `tools/gen_ui_kit.py`, `AGENTS.md` y primeros 9 sprites 1:1 verificados en `assets/sprites/`.

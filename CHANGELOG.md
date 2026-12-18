# Changelog

Todos los cambios relevantes del proyecto se documentan aquí siguiendo [Semantic Versioning](https://semver.org/).

## [0.1.0-alpha] - 2026-12-18 — **Subsuelo B** ("Ultra Mega Archi Beta")
### Agregado
- Nombre oficial del proyecto: **Subsuelo B** (repositorio público MIT).
- Estructura base 100% open-source (MIT) en **Godot Engine 4.8**.
- Biblia Narrativa completa (`docs/NARRATIVE_BIBLE.md`): Mancomunidad Humana (2094), disolución de la IA tras la Crisis Hídrica, Zonas Claras vs. Módulos Periféricos y hegemonía cultural.
- Autoloads principales: `GameState.gd` (estado ético, economía semanal, coimas, familia, libreta y archivo histórico), `CaseDeck.gd` (banco modular JSON sin repeticiones + grafo de personajes cruzados + desclasificación retroactiva) y `AudioFoley.gd` (foley y ambiente 100% procedimental libre de derechos).
- Interfaz 2D sombría de escritorio (`DeskScene.tscn`), documento interactivo arrastrable/volteable/multipágina (`DocumentCard.tscn`), Manual de Verificación, Libreta de Apuntes y 3 sellos (`EXHIBIR`, `DESTRUIR`, `RESERVA SECRETA`).
- Semana 1 completa jugable con Boletín en Vivo, Semanario Planetario de doble voz (*Zonas Claras* vs. *Módulos Periféricos*) y pantalla de Liquidación y Hogar.
- Infraestructura de Arte Pixel Art `480×270` (**Endesga 32**): `docs/art_style.md`, `docs/palette.json`, `tools/pixel_pipeline.py`, `tools/gen_ui_kit.py`, `AGENTS.md` y primeros 9 sprites 1:1 verificados en `assets/sprites/`.

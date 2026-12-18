Proyecto Archivo — Carpeta de Arte Crudo (assets/raw/)
======================================================

Coloca aqui las imagenes fuente sin procesar:
- Bocetos, escaneos o referencias de escritorio/personajes.
- Laminas externas o conceptos generados con Nano Banana (ej. Prologo "Color de Rosas").

REGLA ESTRICTA:
NUNCA referencies archivos de assets/raw/ directamente desde escenas de Godot (.tscn).
Toda imagen cruda debe pasar obligatoriamente por tools/pixel_pipeline.py para
cuantizarse a la paleta Endesga 32 (docs/palette.json), limpiar alpha binario (0 o 255)
y ajustar escala 1:1 para el lienzo logico 480x270:

  python tools/pixel_pipeline.py --input assets/raw/<archivo.png> --output assets/sprites/<subcarpeta>/<archivo.png> --width <px> --trim --preview-scale 4

Ver docs/art_style.md para el checklist completo de QA visual.

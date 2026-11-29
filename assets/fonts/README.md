Familia Gilroy (archivos reales en esta carpeta):

- `Gilroy-Light.ttf` → 300
- `Gilroy-Regular.ttf` → 400
- `Gilroy-Medium.ttf` → 500
- `Gilroy-Bold.ttf` → 700
- `Gilroy-Heavy.ttf` → 800 / 900

Los TTF deben declarar **name ID 1/16 = `Gilroy`** (no `Gilroy-Regular`, etc.).
CanvasKit en Flutter web resuelve por el nombre interno de familia; si cada archivo
usa una familia distinta, cae al fallback del navegador (p. ej. Times New Roman).

No hay SemiBold ni ExtraBold nativos; Flutter elige el peso más cercano (p. ej. w600 → Medium/Bold).

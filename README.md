Generar frames desde vídeos y servir la web

Requisitos:
- Python 3

El extractor funciona sin instalar nada extra. Si `ffmpeg` y `ffprobe` están en PATH,
los usa; si no, recurre al extractor nativo de PowerShell/WPF incluido en el proyecto.

Extraer 120 frames equiespaciados de cada vídeo (inici.mp4, entra_aigua.mp4, entra_cova.mp4):

PowerShell / CMD:

```powershell
python scripts/extract_frames.py
```

El script creará carpetas bajo `frames/` con archivos numerados 0001.jpg..0120.jpg.

Probar la web con un servidor HTTP simple:

```powershell
# desde la carpeta del proyecto
python -m http.server 8000
# abrir en: http://127.0.0.1:8000/index.html
```

Notas:
- Si quieres otra resolución o formato, modifica `scripts/extract_frames.py` o `scripts/extract_frames.ps1`.

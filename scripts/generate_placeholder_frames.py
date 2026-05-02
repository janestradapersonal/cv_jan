"""
Genera imágenes placeholder numeradas en las carpetas frames/* para poder probar la web
sin necesidad de ffmpeg. Produce 120 imágenes por escena con texto del número.
"""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'frames'
SCENES = ['inici','entra_aigua','entra_cova']
COUNT = 120
W, H = 1280, 720

font = None
try:
    font = ImageFont.truetype('arial.ttf', 72)
except Exception:
    font = ImageFont.load_default()

for scene in SCENES:
    folder = OUT / scene
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(COUNT):
        img = Image.new('RGB', (W, H), (30 + (i*3)%200, 20 + (i*5)%200, 40 + (i*7)%200))
        d = ImageDraw.Draw(img)
        txt = f"{scene} - {i+1:03d}"
        try:
            bbox = d.textbbox((0,0), txt, font=font)
            w = bbox[2]-bbox[0]
            h = bbox[3]-bbox[1]
        except Exception:
            try:
                w, h = font.getsize(txt)
            except Exception:
                w, h = 200, 40
        d.text(((W-w)/2, (H-h)/2), txt, fill=(240,240,240), font=font)
        path = folder / f"{i+1:04d}.jpg"
        img.save(path, 'JPEG', quality=85)

print('Placeholder frames generated')

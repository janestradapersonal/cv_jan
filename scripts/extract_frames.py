"""
Script para extraer 120 fotogramas equiespaciados de cada vídeo.

Prioriza ffmpeg si existe en PATH. Si no, llama al extractor nativo de PowerShell
basado en WPF para evitar instalar dependencias adicionales.

Uso:
    python scripts/extract_frames.py

Esto generará en frames/inici/, frames/entra_aigua/, frames/entra_cova/ archivos
JPEG numerados 0001.jpg..0120.jpg
"""
import subprocess
import shlex
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VIDEOS = [
    (ROOT / 'inici.mp4', ROOT / 'frames' / 'inici'),
    (ROOT / 'entra_aigua.mp4', ROOT / 'frames' / 'entra_aigua'),
    (ROOT / 'entra_cova.mp4', ROOT / 'frames' / 'entra_cova'),
    (ROOT / 'aguantant_temps.mp4', ROOT / 'frames' / 'aguantant_temps'),
]
FRAMES_PER_VIDEO = 120
PS1_EXTRACTOR = ROOT / 'scripts' / 'extract_frames.ps1'


def run(cmd):
    print('> ' + cmd)
    subprocess.run(shlex.split(cmd), check=True)


def has_ffmpeg() -> bool:
    return bool(shutil.which('ffmpeg') and shutil.which('ffprobe'))


def get_duration(path: Path) -> float:
    # usa ffprobe para obtener la duración en segundos
    cmd = f'ffprobe -v error -show_entries format=duration -of json "{path}"'
    p = subprocess.run(shlex.split(cmd), stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    info = json.loads(p.stdout)
    return float(info['format']['duration'])


def extract_frames(video_path: Path, out_dir: Path, count: int = FRAMES_PER_VIDEO):
    out_dir.mkdir(parents=True, exist_ok=True)
    duration = get_duration(video_path)
    print(f'Video: {video_path.name} duration={duration:.2f}s -> extracting {count} frames')

    for i in range(count):
        t = (i / max(1, count - 1)) * duration
        target = out_dir / f'{i+1:04d}.jpg'
        # ffmpeg: buscar a tiempo -ss y extraer 1 frame (-frames:v 1)
        cmd = f'ffmpeg -y -ss {t:.6f} -i "{video_path}" -frames:v 1 -q:v 2 "{target}"'
        run(cmd)


if __name__ == '__main__':
    if has_ffmpeg():
        for video, folder in VIDEOS:
            if not video.exists():
                print(f'Warning: {video} not found, skipping')
                continue
            extract_frames(video, folder)
        print('Done.')
    else:
        if not PS1_EXTRACTOR.exists():
            raise FileNotFoundError(f'No ffmpeg in PATH and native extractor not found: {PS1_EXTRACTOR}')
        cmd = [
            'powershell',
            '-ExecutionPolicy', 'Bypass',
            '-File', str(PS1_EXTRACTOR),
        ]
        subprocess.run(cmd, check=True)

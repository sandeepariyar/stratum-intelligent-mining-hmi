"""Compress native captures for the web study, retaining original pixels in the QA archive."""
from pathlib import Path
from PIL import Image
import sys
src=Path(sys.argv[1])
dst=Path(__file__).resolve().parents[1]/'docs'
for name in 'bay haul operations perception planning discharge twin exploded diagnostics cab link-loss compact turn'.split():
    im=Image.open(src/(name+'.png'))
    assert im.size==((1280,800) if name=='compact' else (1920,1080))
    im.convert('RGB').save(dst/(name+'.webp'),quality=92,method=5)
for name in ('clay-front','clay-rear'):
    Image.open(dst/(name+'.png')).convert('RGB').save(dst/(name+'.webp'),quality=91,method=5)

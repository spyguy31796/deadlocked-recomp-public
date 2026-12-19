# contact.py DIR [COLS]: tile DIR/frame_*.png into DIR/contact.png (private evidence, never committed)
import glob, os, sys
from PIL import Image
d = sys.argv[1]; cols = int(sys.argv[2]) if len(sys.argv) > 2 else 5
fs = sorted(glob.glob(os.path.join(d, "frame_*.png")))
W, H = 256, 224; rows = (len(fs) + cols - 1) // cols
m = Image.new("RGB", (W * cols, H * rows))
for i, f in enumerate(fs):
    m.paste(Image.open(f).convert("RGB").resize((W, H)), ((i % cols) * W, (i // cols) * H))
m.save(os.path.join(d, "contact.png")); print(len(fs), "frames ->", os.path.join(d, "contact.png"))

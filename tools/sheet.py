#!/usr/bin/env python3
"""tools/sheet.py out.png cols height img... : contact sheet"""
import sys
from PIL import Image
out, cols, h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
ims = [Image.open(p).convert("RGB") for p in sys.argv[4:]]
ims = [i.resize((int(i.width * h / i.height), h), Image.LANCZOS) for i in ims]
w = max(i.width for i in ims) + 10; rows = (len(ims) + cols - 1) // cols
s = Image.new("RGB", (w * cols, (h + 10) * rows), "#888")
for k, i in enumerate(ims): s.paste(i, (k % cols * w, k // cols * (h + 10)))
s.save(out)

#!/usr/bin/env python3
"""Pack assets/icon/icon.png into a Windows icon with every size Explorer asks for."""
from PIL import Image
Image.open("assets/icon/icon.png").save("assets/icon/icon.ico", sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)])

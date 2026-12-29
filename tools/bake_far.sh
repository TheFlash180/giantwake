#!/bin/bash
# pictures of the firs for the far distance (run after changing the trees)
cd "$(dirname "$0")/.."
timeout 160 xvfb-run -a godot --path game --audio-driver Dummy --resolution 320x180 --windowed -- --bake=/opt/raw/firfar.png 2>&1 | grep -iE 'error' | head -5
python3 - <<'P'
from PIL import Image
import numpy as np
from scipy.ndimage import distance_transform_edt as edt
a=np.asarray(Image.open('/opt/raw/firfar.png').convert('RGBA')); idx=edt(a[...,3]<128,return_distances=False,return_indices=True)
Image.fromarray(np.dstack([a[...,:3][tuple(idx)],a[...,3]])).resize((768,512),Image.LANCZOS).save('game/assets/tex/firfar_a.png')
P

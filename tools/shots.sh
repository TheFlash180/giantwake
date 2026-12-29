#!/bin/bash
# several pictures at once, three at a time, then one contact sheet: tools/shots.sh sheet "name|cam|options" ...
cd "$(dirname "$0")/.."; s=$1; shift; names=()
for a in "$@"; do IFS='|' read -r n c o <<<"$a"; names+=("$n"); while [ "$(jobs -rp | wc -l)" -ge 3 ]; do sleep .3; done; tools/shot.sh "$n" "$c" $o & done; wait
python3 - "$s" "${names[@]}" <<'P'
import sys
from PIL import Image
n=sys.argv[2:]; im=[Image.open(f'shots/{x}.png').convert('RGB').resize((960,540)) for x in n]; w=2 if len(im)>1 else 1
a=Image.new('RGB',(960*w,540*((len(im)+w-1)//w)))
for i,p in enumerate(im): a.paste(p,(i%w*960,i//w*540))
a.save(f'shots/{sys.argv[1]}.jpg',quality=88)
P

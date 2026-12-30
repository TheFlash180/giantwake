#!/bin/bash
# tools/film.sh sheet step step ...   plays the real game with its menus and takes pictures (see game/tests/film.gd) -> shots/sheet.jpg
cd "$(dirname "$0")/.."; tools/check.sh || exit 1; S=$1; shift; mkdir -p shots; D=$(mktemp -d /tmp/filmXXXX); python3 -c 'import sys,json;json.dump(sys.argv[2:],open(sys.argv[1]+"/film.json","w"))' $D "$@"
exec 9>${LOCK:-/tmp/shots.lock}      # one at a time; LOCK=/tmp/shots2.lock for a second row; flock 9
timeout ${T:-100} xvfb-run -a -s "-screen 0 1920x1080x24" godot --path game --audio-driver Dummy --fixed-fps 60 --resolution ${RES:-1280x720} --windowed -- --film=$D/film.json --out=$D ${ARGS} 2>&1 | grep --line-buffered -vE '^(Godot|Vulkan|$)|leaked|at: |godot-cpu-note|^trees' | head -${LINES_MAX:-20}
flock -u 9
python3 - $D $S "$@" <<'P'
import sys,os
from PIL import Image
D,S,*st=sys.argv[1:]; im=[Image.open(f'{D}/{x[5:]}.png').convert('RGB') for x in st if x.startswith('snap:') and os.path.exists(f'{D}/{x[5:]}.png')]; w=2 if len(im)>1 else 1
if not im: sys.exit('no pictures')
a=Image.new('RGB',(960*w,540*((len(im)+w-1)//w)))
for i,p in enumerate(im): a.paste(p.resize((960,540)),(i%w*960,i//w*540))
a.save(f'shots/{S}.jpg',quality=90)
P

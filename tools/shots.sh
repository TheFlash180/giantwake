#!/bin/bash
# tools/shots.sh sheet "name|cam|key=value ..." ...   -> shots/name.png and shots/sheet.jpg. All in one run of the game.
cd "$(dirname "$0")/.."; tools/check.sh || exit 1; mkdir -p shots; export J=$(mktemp /tmp/shotsXXXX.json)
python3 - "$@" <<'P'
import sys,json,os
o=[]
for a in sys.argv[2:]:
    n,c,*k=a.split('|'); d=dict(x.split('=',1) for x in (k[0].split() if k else [])); f=os.path.abspath(f'shots/{n}.png')
    if os.path.exists(f): os.remove(f)
    o.append(dict(d,cam=c,out=f))
json.dump(o,open(os.environ['J'],'w'))
P
exec 9>/tmp/shots.lock; flock 9   # one picture run at a time on this machine
timeout ${T:-110} xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --audio-driver Dummy --resolution ${RES:-960x540} --windowed -- --shot=$J ${ARGS} 2>&1 | grep --line-buffered -vE '^(Godot|Vulkan|$)|leaked|at: |godot-cpu-note' | head -${LINES_MAX:-20}
flock -u 9
python3 - "$@" <<'P'
import sys,os
from PIL import Image
im=[Image.open(f).convert('RGB').resize((960,540)) for f in (f'shots/{x.split("|")[0]}.png' for x in sys.argv[2:]) if os.path.exists(f)]; w=2 if len(im)>1 else 1
if not im: sys.exit('no pictures')
a=Image.new('RGB',(960*w,540*((len(im)+w-1)//w)))
for i,p in enumerate(im): a.paste(p,(i%w*960,i//w*540))
a.save(f'shots/{sys.argv[1]}.jpg',quality=88)
P

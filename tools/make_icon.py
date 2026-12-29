#!/usr/bin/env python3
"""The game's icon: Burr's one lit eye inside a rim, on a dusk ground. -> game/assets/ui/icon.png, packaging/giantwake.ico, packaging/side.bmp, packaging/head.bmp"""
from PIL import Image,ImageDraw,ImageFilter
import math
def art(n):
    S=n*4; im=Image.new('RGBA',(S,S)); g=Image.new('RGB',(1,256)); [g.putpixel((0,y),(int(24+y*.26),int(36+y*.14),int(52+y*.02))) for y in range(256)]
    m=Image.new('L',(S,S),0); ImageDraw.Draw(m).rounded_rectangle((0,0,S-1,S-1),S*.2,fill=255); im.paste(g.resize((S,S)),(0,0),m)
    d=ImageDraw.Draw(im); c=S/2
    def ring(r,w,f): d.ellipse((c-r,c-r,c+r,c+r),outline=f,width=int(w))
    for i in range(20):
        a=i*math.tau/20; p=lambda r,q:(c+r*math.cos(a+q),c+r*math.sin(a+q)); d.polygon([p(S*.385,-.09),p(S*.435,-.07),p(S*.435,.07),p(S*.385,.09)],fill=(216,204,176))
    ring(S*.395,S*.075,(216,204,176)); ring(S*.335,S*.022,(150,72,36))
    for i in range(6): a=i*math.tau/6+.26; d.line((c+S*.17*math.cos(a),c+S*.17*math.sin(a),c+S*.325*math.cos(a),c+S*.325*math.sin(a)),fill=(196,94,42),width=int(S*.042))
    d.ellipse((c-S*.195,)*2+(c+S*.195,)*2,fill=(38,42,46)); ring(S*.195,S*.022,(216,204,176))
    gl=Image.new('RGBA',(S,S)); ImageDraw.Draw(gl).ellipse((c-S*.135,)*2+(c+S*.135,)*2,fill=(255,170,60,255)); im=Image.alpha_composite(im,gl.filter(ImageFilter.GaussianBlur(S*.045))); d=ImageDraw.Draw(im)
    for y in (-.062,0,.062): d.rounded_rectangle((c-S*.082,c+S*y-S*.021,c+S*.082,c+S*y+S*.021),S*.021,fill=(255,226,160))
    im.putalpha(Image.composite(im.getchannel('A'),Image.new('L',(S,S)),m)); return im.resize((n,n),Image.LANCZOS)
a=art(512); a.save('game/assets/ui/icon.png'); a.save('packaging/giantwake.ico',sizes=[(k,k) for k in (16,24,32,48,64,128,256)])
b=Image.new('RGB',(164,314),(26,34,42)); k=art(132); b.paste(k,(16,60),k); b.save('packaging/side.bmp')
h=Image.new('RGB',(150,57),(255,255,255)); k=art(50); h.paste(k,(96,3),k); h.save('packaging/head.bmp')

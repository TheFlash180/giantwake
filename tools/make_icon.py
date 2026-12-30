#!/usr/bin/env python3
"""The game's icon: Burr's face inside a rim, on a dusk ground. -> game/assets/ui/icon.png, packaging/giantwake.ico, packaging/side.bmp, packaging/head.bmp"""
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
    # the helmet, its dark visor and two bright eyes
    def egg(x0,y0,x1,y1,r,f): d.rounded_rectangle((c+S*x0,c+S*y0,c+S*x1,c+S*y1),S*r,fill=f)
    egg(-.232,-.252,.232,.242,.205,(96,88,72)); egg(-.222,-.246,.222,.228,.198,(232,224,204)); egg(-.034,-.246,.034,-.115,.012,(222,118,44))
    egg(-.200,-.082,.200,.142,.098,(60,54,48)); egg(-.186,-.068,.186,.128,.088,(10,16,22))
    gl=Image.new('RGBA',(S,S)); g=ImageDraw.Draw(gl); E=[(c+S*(x-.058),c-S*.032,c+S*(x+.058),c+S*.092) for x in (-.086,.086)]
    for e in E: g.rounded_rectangle(e,S*.034,fill=(40,170,255,255))
    im=Image.alpha_composite(im,gl.filter(ImageFilter.GaussianBlur(S*.022))); d=ImageDraw.Draw(im)
    for e in E: d.rounded_rectangle(e,S*.034,fill=(150,232,255))
    im.putalpha(Image.composite(im.getchannel('A'),Image.new('L',(S,S)),m)); return im.resize((n,n),Image.LANCZOS)
a=art(512); a.save('game/assets/ui/icon.png'); a.save('packaging/giantwake.ico',sizes=[(k,k) for k in (16,24,32,48,64,128,256)])
b=Image.new('RGB',(164,314),(26,34,42)); k=art(132); b.paste(k,(16,60),k); b.save('packaging/side.bmp')
h=Image.new('RGB',(150,57),(255,255,255)); k=art(50); h.paste(k,(96,3),k); h.save('packaging/head.bmp')

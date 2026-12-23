# Regenerates the app icon. Requires Pillow. Run from the repository root.
from PIL import Image, ImageDraw, ImageFilter
S=4096; k=S/1024
def box(a,b,c,d): return [a*k,b*k,c*k,d*k]
def mask(b,r):
    m=Image.new('L',(S,S),0); ImageDraw.Draw(m).rounded_rectangle(b,r*k,fill=255); return m
def grad(top,bot,y0,y1):
    g=Image.new('RGB',(1,S))
    for y in range(S):
        t=min(1,max(0,(y/k-y0)/(y1-y0)))
        g.putpixel((0,y),tuple(round(a+(b-a)*t) for a,b in zip(top,bot)))
    return g.resize((S,S))
img=Image.new('RGBA',(S,S),(0,0,0,0))
tile=mask(box(100,100,924,924),186)
sh=Image.new('RGBA',(S,S),(0,0,0,0))
sh.paste((0,0,0,70),(0,int(12*k)),tile)
img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(14*k)))
img.paste(grad((250,248,244),(228,224,217),100,924),(0,0),tile)
d=ImageDraw.Draw(img)
ink=(36,38,43,255)
# monitor
d.rounded_rectangle(box(212,262,812,662),44*k,fill=ink)
d.rectangle(box(480,660,544,736),fill=ink)
d.rounded_rectangle(box(382,724,642,764),20*k,fill=ink)
# volume steps
for i,h in enumerate([70,118,166,214,262]):
    x=308+i*88
    col=(255,126,54,255) if i<3 else (84,87,94,255)
    d.rounded_rectangle(box(x,596-h,x+56,596),18*k,fill=col)
img=img.resize((1024,1024),Image.LANCZOS)
img.save('docs/images/icon.png')
img.save('Resources/AppIcon.icns')

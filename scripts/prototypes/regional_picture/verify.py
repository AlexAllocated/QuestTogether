"""Compare the compiled WoW atlases and director, including the wipes, to the approved masters."""
from functools import lru_cache
from pathlib import Path
from bisect import bisect_right
from PIL import Image, ImageChops, ImageDraw
import argparse, json, math, re, subprocess
import numpy as np
P=argparse.ArgumentParser()
P.add_argument('locale');P.add_argument('--root',type=Path,default=Path.cwd());P.add_argument('--proof',action='store_true')
P.add_argument("--work",type=Path,default=Path(".local/promo-visuals"))
P.add_argument("--masters",type=Path,help="Directory of ChocolateBars-LOCALE.mp4 exports")
args=P.parse_args()
work=args.work
data=json.loads((work/'compiled.json').read_text())
path=args.root/'Media/LoginAnnouncements/Regional'
role=data['roles'][args.locale];timeline=data['timeline']
times=[v[0] for v in timeline]
@lru_cache(maxsize=80)
def texture(name):return Image.open(path/(name+'.blp')).convert('RGBA')
@lru_cache(maxsize=20)
def view(idx):
    width,height,*cells=data['images'][idx-1];s=data['cell']
    img=Image.new('RGBA',(width,height));cols=math.ceil(width/s)
    for i,c in enumerate(cells):
        if not c:continue
        page,u,v,w,h,dx,dy=data['tiles'][c-1]
        crop=texture(data['pages'][page-1][0]).crop((u,v,u+w,v+h))
        img.paste(crop,((i%cols)*s+dx,(i//cols)*s+dy))
    return img
def render(n):
    _,edge,*ops=timeline[bisect_right(times,n)-1]
    out=Image.new('RGBA',(960,720))
    for i,op in enumerate(ops):
        k,x,y,w,h,*params=op
        a,alpha,r,g,b=params or (0,1,1,1,1)
        tile=view(role[k-1]).resize((max(1,round(w)),max(1,round(h))),Image.Resampling.LANCZOS)
        if min(alpha,r,g,b)<1:
            tile=Image.merge('RGBA',tuple(chan.point(lambda q:round(q*v)) if v<1 else chan for chan,v in zip(tile.split(),(r,g,b,alpha))))
        if a:
            old=tile.size
            tile=tile.rotate(math.degrees(a),Image.Resampling.BICUBIC,expand=True)
            x+=(old[0]-tile.width)/2;y+=(old[1]-tile.height)/2
        if edge and i==1:
            layer=Image.new('RGBA',out.size);layer.alpha_composite(tile,(round(x),round(y)))
            mask=Image.new('L',out.size);mk=texture('TearMask').getchannel('A').resize((2304,720),Image.Resampling.BILINEAR)
            mask.paste(mk,(round(edge-1250),0));out=Image.composite(layer,out,mask)
            roll=texture('TearEdge').resize((2304,720),Image.Resampling.BILINEAR)
            out.alpha_composite(roll,(round(edge-1250),0))
        else:out.alpha_composite(tile,(round(x),round(y)))
    assert out.getchannel('A').getextrema()==(255,255),n
    return out.convert('RGB')
samples = [
    0, 182, 240, 306, 365, 440, 476, 515, 535, 612, 700, 794,
    855, 917, 1002, 1095, 1100, 1117, 1160, 1195, 1255, 1335, 1390, 1539,
    1550, 1599, 1705, 1719, 1750, 1815, 1960, 2070, 2199, 2203, 2210, 2264,
    2340, 2440, 2520, 2577, 2587, 2602, 2709, 2850,
]
expr='+'.join(f'eq(n\\,{s})' for s in samples)
video=Path('.local/commercial-localization')/f'film-{args.locale}.mp4'
if args.masters:
    video=args.masters / f'ChocolateBars-{args.locale}.mp4'
if args.locale == 'enUS' and not args.masters:
    manifest = (args.root / 'NewsCommercialFilm.lua').read_text()
    prefix = re.search(r'prefix="(Cable[0-9a-f]+)"', manifest)[1]
    tracks = [[int(v) for v in line.split(',')] for line in re.findall(r'^  \{([\d,]+)\},', manifest, re.M)]
    size = 60
    @lru_cache(maxsize=40)
    def english_page(page):
        return Image.open(path.parent / f'{prefix}{page:03}.blp').convert('RGB')
    def reference(index, n):
        canvas = Image.new('RGB',(960,720))
        for i, track in enumerate(tracks):
            slot = track[2*bisect_right(track[::2],n)-1]
            page, cell = divmod(slot, 1024)
            y, x = divmod(cell, 32)
            left, top = x*64+2, y*64+2
            canvas.paste(english_page(page).crop((left,top,left+size,top+size)),((i%16)*size,(i//16)*size))
        return canvas.resize((480,360),Image.Resampling.LANCZOS)
else:
    buf=subprocess.check_output(['ffmpeg','-nostdin','-v','error','-threads','2','-filter_threads','2','-i',str(video),'-vf',f'select={expr},scale=480:360','-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','-'])
    size=480*360*3
    assert len(buf)==len(samples)*size
    def reference(index,n):
        return Image.frombytes('RGB',(480,360),buf[index*size:(index+1)*size])
errors=[]
rows=[]
for i,n in enumerate(samples):
    prior=reference(i,n)
    rebuilt=render(n).resize((480,360),Image.Resampling.LANCZOS)
    diff=np.abs(np.asarray(prior).astype(np.int16)-np.asarray(rebuilt))
    errors.append((n,round(float(np.mean(diff)),2)))
    if args.proof and n in (0,240,306,612,855,1160,1255,1960,2203,2264,2587,2709):
        row=Image.new('RGB',(640,240))
        row.paste(prior.resize((320,240)),(0,0));row.paste(rebuilt.resize((320,240)),(320,0));rows.append(row)
if rows:
    sheet=Image.new('RGB',(1280,240*math.ceil(len(rows)/2)))
    for i,row in enumerate(rows):sheet.paste(row,((i%2)*640,i//2*240))
    sheet.save(work/(args.locale+'-shot-check.jpg'),quality=91)
    preview=Image.new('RGB',(960,720))
    for i,n in enumerate((240,855,1960,2264)):
        preview.paste(render(n).resize((480,360),Image.Resampling.LANCZOS),((i%2)*480,(i//2)*360))
    preview.save(work/(args.locale+'-art.jpg'),quality=94)
print(args.locale,errors,flush=True)
assert max(v for n,v in errors)<10,errors

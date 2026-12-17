"""Compile regional studio captures into shared BC1/BC3 artwork and one camera timeline."""
from bisect import bisect_right
from collections import defaultdict
from functools import lru_cache
from hashlib import sha256
from pathlib import Path
from PIL import Image, ImageDraw
import argparse, json, math, sys
import numpy as np

ROOT=Path.cwd()
WORK=ROOT/'.local/promo-visuals'
sys.path.insert(0,str(ROOT/'scripts'))
from build_commercial_art import blp
parser=argparse.ArgumentParser()
parser.add_argument('locales',nargs='+')
parser.add_argument('--output',type=Path,default=ROOT)
parser.add_argument("--work",type=Path,default=WORK,help="Capture and compiled timeline directory")
args=parser.parse_args()
WORK=args.work
output=args.output
art=output/'Media/LoginAnnouncements/Regional'
art.mkdir(parents=True,exist_ok=True)
side=60
sheet=1024
pad=2

def lua(x):
    if isinstance(x,list) or isinstance(x,tuple):return '{'+','.join(map(lua,x))+'}'
    if isinstance(x,dict):return '{'+','.join('['+lua(k)+']='+lua(v) for k,v in x.items())+'}'
    if isinstance(x,str):return json.dumps(x,ensure_ascii=False)
    if isinstance(x,float):return format(x,'.7g')
    return str(x)

tile_ids={};tile_data=[];tile_owners=[];asset_ids={};assets=[]
def add_image(path,locale):
    im=Image.open(path).convert("RGBA")
    width,height=im.size
    # Two neighboring texels on each side prevent seams when a sprite is rotated.
    raw=np.asarray(im)
    padded=np.pad(raw,((pad,pad),(pad,pad),(0,0)),mode='edge')
    tilelist=[width,height]
    for y in range(0,height,side):
        for x in range(0,width,side):
            rw,rh=min(side,width-x),min(side,height-y)
            alpha=raw[y:y+rh,x:x+rw,3]
            if not alpha.any():
                tilelist.append(0);continue
            xx=np.flatnonzero(alpha.any(axis=0));yy=np.flatnonzero(alpha.any(axis=1))
            dx,dy=int(xx[0]),int(yy[0]);w,h=int(xx[-1])+1-dx,int(yy[-1])+1-dy
            pixels=np.ascontiguousarray(padded[y+dy:y+dy+h+pad*2,x+dx:x+dx+w+pad*2])
            opaque=int(pixels[:,:,3].min())==255
            data=pixels.tobytes()
            key=(dx,dy,w,h,sha256(data).digest())
            idx=tile_ids.get(key)
            if idx is None:
                idx=len(tile_data)+1;tile_ids[key]=idx
                tile_data.append((dx,dy,w,h,opaque,data));tile_owners.append(set())
            tile_owners[idx-1].add(locale)
            tilelist.append(idx)
    k=tuple(tilelist)
    if k not in asset_ids:
        asset_ids[k]=len(assets)+1;assets.append(tilelist)
    return asset_ids[k]

def capture(locale):
    folder=WORK/'capture'/locale
    frames=json.loads((folder/'frames.json').read_text())
    refs={}
    for _,_,ops in frames:
        for row in ops:
            n=row[0]
            if n not in refs:refs[n]=add_image(folder/f'{n}.png',locale)
            row[0]=refs[n]
    print(locale,len(refs),len(tile_ids),'tiles so far',flush=True)
    return frames

streams={lang:capture(lang) for lang in args.locales}
times=sorted({row[0] for stream in streams.values() for row in stream})
cursors={lang:0 for lang in streams}
resources={};roles={loc:[] for loc in args.locales};timeline=[]
for t in times:
    snapshots=[]
    for lang,seq in streams.items():
        i=cursors[lang]
        while i+1<len(seq) and seq[i+1][0]<=t:i+=1
        cursors[lang]=i;snapshots.append(seq[i])
    first=snapshots[0]
    assert all(s[1]==first[1] and len(s[2])==len(first[2]) for s in snapshots),(t,'shot mismatch')
    program=[t,first[1]]
    for j,row in enumerate(first[2]):
        allrows=[s[2][j] for s in snapshots]
        assert all(max(abs(a-b) for a,b in zip(row[1:],r[1:]))<.15 for r in allrows),(t,j,'camera mismatch')
        vector=tuple(r[0] for r in allrows)
        if vector not in resources:
            resources[vector]=len(resources)+1
            for lang,img in zip(args.locales,vector):roles[lang].append(img)
        values=[resources[vector],*[round(v,3) for v in row[1:5]]]
        if any(v!=d for v,d in zip(row[5:],(0,1,1,1,1))):
            values.extend(row[5:])
        program.append(values)
    if not timeline or timeline[-1][1:]!=program[1:]:timeline.append(program)
# Shelf allocation grouped by all languages or individual languages to limit GPU residency.
families=defaultdict(list)
for i,row in enumerate(tile_data):
    owners=tile_owners[i]
    families[(row[4],next(iter(owners)) if len(owners)==1 else 'shared')].append(i)
tiles=[None]*len(tile_data);pages=[]
def emit(chunks,opaque,height):
    pw=sheet;ph=min(sheet,1<<(height-1).bit_length())
    page=Image.new('RGBA',(pw,ph),(0,0,0,255 if opaque else 0))
    index=len(pages)+1
    for i,px,py in chunks:
        dx,dy,w,h,_,data=tile_data[i]
        tile=Image.frombytes('RGBA',(w+2*pad,h+2*pad),data)
        page.paste(tile,(px,py))
        tiles[i]=[index,px+pad,py+pad,w,h,dx,dy]
    digest=sha256(page.tobytes()).hexdigest()[:16]
    name='Region'+digest
    blp(art/(name+'.blp'),page,opaque)
    pages.append([name,pw,ph])
for (opaque,owner),group in sorted(families.items(),key=lambda item:(item[0][1]!='shared',item[0])):
    batch=[];x=y=hrow=0
    for i in sorted(group,key=lambda i:(-tile_data[i][3],-tile_data[i][2],i)):
        _,_,w,h,*_=tile_data[i];cw=(w+2*pad+3)//4*4;ch=(h+2*pad+3)//4*4
        if x+cw>sheet:y+=hrow;x=0;hrow=0
        if y+ch>sheet:
            emit(batch,opaque,y);batch=[];x=y=hrow=0
        batch.append((i,x,y));x+=cw;hrow=max(hrow,ch)
    if batch:emit(batch,opaque,y+hrow)
# One moving mask and foil edge recreate every full-screen tear in the flavor tour.
# Texture space is 2304 by 720 stage units, with an opaque left half.
for kind in ('TearMask','TearEdge'):
    im=Image.new('RGBA',(2048,512));d=ImageDraw.Draw(im)
    pts=[(round((1250+.75*(-105+y*.27+(5 if j%2 else -4)))*2048/2304),round(y*512/720))
         for j,y in enumerate(range(-8,741,12))]
    if kind=='TearMask':d.polygon([(-8,-8),*pts,(-8,530)],fill='white')
    else:
        d.line(pts,fill='#674654',width=4)
        d.line([(x-2,y) for x,y in pts],fill='#fff1d4',width=2)
    blp(art/(kind+'.blp'),im,False)
locale_pages={loc:sorted({tiles[t-1][0] for img in set(ids) for t in assets[img-1][2:] if t})
              for loc,ids in roles.items()}
data={'localePages':locale_pages,'width':960,'height':720,'fps':60,'frames':2710,'cell':side,'pages':pages,'roles':roles,'timeline':timeline,'tiles':tiles,'images':assets}
(WORK/'compiled.json').write_text(json.dumps(data,separators=(',',':')))
# Texture chunks use a fixed-width printable byte representation. Decode only the
# selected language's sprites in WoW. Other editions occupy compact strings.
digits="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
def field(n,size):
    if not 0<=n<64**size:raise ValueError((n,size))
    return ''.join(digits[(n//64**i)%64] for i in range(size-1,-1,-1))
cell_string=''.join(''.join(field(n,sz) for n,sz in zip(tile,(2,2,2,1,1,1,1))) for tile in tiles)
image_strings=[field(img[0],2)+field(img[1],2)+''.join(field(k,3) for k in img[2:]) for img in assets]
f=output/'NewsCommercialPictureData.lua'
with f.open('w') as fp:
    fp.write('-- Generated from the approved regional artwork.\nlocal _, ns = ...\nns.commercialPicture = {\n')
    for key,val in {**data,'images':image_strings,'tiles':cell_string}.items():
        if isinstance(val,list):
            fp.write(key+' = {\n')
            for row in val:fp.write(lua(row)+',\n')
            fp.write('},\n')
        else:fp.write(key+' = '+lua(val)+',\n')
    fp.write('}\n_G.QuestTogether.newsCommercialFilm = ns.commercialPicture\n')
print(len(pages),'pages;',len(tiles),'tiles;',len(assets),'sprites;',len(timeline),'timeline entries;',f.stat().st_size,'Lua bytes')

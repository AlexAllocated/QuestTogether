"""Build the isolated WoW opening-scene proof from the editable commercial studio."""
from collections import defaultdict
from functools import lru_cache
from pathlib import Path
from PIL import Image
import hashlib, json, math, os, re, shutil, subprocess, sys

ROOT = Path.cwd()
WORK = ROOT / ".local/shared-opening"
OUT = WORK / "QuestTogetherPeelLab"
CB = Path(os.environ["CB_REPO"])
STUDIO = Path(os.environ["QT_CUT"])
REG = ROOT / ".local/commercial-localization"
sys.path.insert(0, str(ROOT / "scripts"))
from build_commercial_art import blp
from commercial_loadout import load_icons
import plan, product, film, setdesign
from localized_wrappers import font
LOCALES = ["enUS"] + sorted(p.stem for p in (ROOT / "scripts/commercial_locales").glob("*.json"))
start, stop = plan.points[0][0], plan.OPEN_MAP_FRAME
OUT.mkdir(parents=True,exist_ok=True)
shutil.copyfile(Path(__file__).with_name("Player.lua"), OUT / "Player.lua")
interfaces = next(line for line in (ROOT / "QuestTogether.toc").read_text().splitlines() if line.startswith("## Interface:"))
(OUT / "QuestTogetherPeelLab.toc").write_text(interfaces + "\n## Title: QuestTogether commercial preview\n## Notes: Local shared-art opening peel prototype\nScene.lua\nPlayer.lua\n")
os.chdir(CB)
sys.path.insert(0,str(CB / ".local/flavor-tours"))
import render_webp
import importlib.util
spec=importlib.util.spec_from_file_location("gallery_painter",CB / ".local/flavor-tours/build.py")
painter=importlib.util.module_from_spec(spec);spec.loader.exec_module(painter)
paint=painter.paint
glyphs=load_icons(STUDIO/"in-game-promo-v2/bar-loadout/icons")["Base"]
stored, assets = {}, {}
folder=OUT/"Art";folder.mkdir(exist_ok=True)

def store(name, im, opaque=False):
    im=im.convert("RGBA")
    digest=hashlib.sha256(str(im.size).encode()+im.tobytes()).digest()
    if digest in stored:return stored[digest]
    width,height=(1<<(d-1).bit_length() for d in im.size)
    padded=Image.new("RGBA",(width,height))
    padded.paste(im)
    # Filtering at a cropped edge must extend the boundary texels.
    if im.width<width:padded.paste(im.crop((im.width-1,0,im.width,im.height)),(im.width,0))
    if im.height<height:padded.paste(im.crop((0,im.height-1,im.width,im.height)),(0,im.height))
    blp(folder/(name+".blp"),padded,opaque)
    stored[digest]=name
    assets[name]=[width,height]
    return name

def sprite(name,im,x,y,scale,depth,opaque=False):
    bounds=im.getbbox()
    if not bounds:return None
    im=im.crop(bounds)
    texture=store(name,im,opaque)
    aw,ah=assets[texture]
    return [depth,texture,x+bounds[0]/scale,y+bounds[1]/scale,im.width/scale,im.height/scale,0,im.width/aw,0,im.height/ah,1]

def capture(loc):
    env={**os.environ,"CB_PROMO_LOCALE":loc}
    result=subprocess.check_output([str(REG/"bin/lua5.1"),".local/flavor-tours/scene.lua","ansi","chocolate","single"],env=env,text=True)
    rows=result.splitlines();split=rows.index("revealing");first=next(i for i,r in enumerate(rows) if r.startswith("frame\t"))
    poses=defaultdict(list);stage={}
    for line in rows[first:]:
        tag,k,*v=line.split("\t");k=int(k)
        if tag=="frame":stage[k]=tuple(map(int,v))
        elif tag=="pose":poses[k].append(v)
    return rows[1:split],rows[split+1:first],poses,stage

@lru_cache(None)
def source_texture(name):
    for suffix in (".blp",".tga"):
        f=CB/"Media"/(name+suffix)
        if f.exists():
            with Image.open(f) as im:return im.convert("RGBA")
    raise ValueError(name)
@lru_cache(None)
def unmasked_asset(name):
    return store(name, source_texture(name))

@lru_cache(None)
def stock_asset(name,mask,uv,w,h):
    src=source_texture(name)
    if mask!="-":
        # The native mask is relative to this section of the slab.
        from PIL import ImageChops
        u,r,t,b=uv;rect=(round(u*src.width),round(t*src.height),round(r*src.width),round(b*src.height))
        src=src.crop(rect)
        opacity=source_texture(mask).getchannel("A").resize(src.size,Image.Resampling.LANCZOS)
        src.putalpha(ImageChops.multiply(src.getchannel("A"),opacity))
        maskname=name+mask
        tex=store(maskname,src)
        aw,ah=assets[tex]
        return tex,(0,src.width/aw,0,src.height/ah)
    return unmasked_asset(name),uv

def local_print(name,uses,slug):
    src=source_texture(name)
    us=[float(v[i]) for v in uses for i in (8,9)]
    vs=[float(v[i]) for v in uses for i in (10,11)]
    x1=max(0,math.floor(min(us)*src.width)-1);x2=min(src.width,math.ceil(max(us)*src.width)+1)
    y1=max(0,math.floor(min(vs)*src.height)-1);y2=min(src.height,math.ceil(max(vs)*src.height)+1)
    im=src.crop((x1,y1,x2,y2))
    tex=store(slug,im);aw,ah=assets[tex]
    return tex,(src.width/aw,-x1/aw,src.height/ah,-y1/ah)

def headers(rows,loc,tag,z):
    selected=[r for r in rows if r.split("\t")[0] in ("printStyle","header","gear","lock","lockPose","candy")]
    selected += [r.rsplit("\t",1)[0]+"\t0" for r in rows if r.startswith("art\t")]
    im,(x,y)=paint.render_live("\n".join(selected),3,glyphs=glyphs)
    return sprite(loc+tag,im,x/3,y/3,3,z)

def baseplate(rows,tag):
    selected=[r for r in rows if r.split("\t")[0] not in ("header","gear","lock","candy")]
    im,(x,y)=paint.render_live("\n".join(selected),3,glyphs=glyphs)
    # The projection displays just over one pixel per native HUD unit.
    im=im.resize((round(im.width*2/3),round(im.height*2/3)),Image.Resampling.LANCZOS)
    return sprite(tag,im,x/3,y/3,2,1)

def native_id(artrow):
    page,u,v,t,b,*_=artrow
    return (int(page),*(round(a,8) for a in (u,v,t,b)))

def camera_track(stage):
    art=product.ATLAS
    peel=art.split("\n\tpeel = {")[1].split("\n\t},",1)[0]
    grids=[[int(x) for x in seq.split(",")] for seq in re.findall(r"\{([\d,]+)\}",peel)]
    phase_start=next(k for k,s in stage.items() if s[0])
    phases=[0,*range(phase_start,max(stage)+1),-1]
    assert len(phases)==len(grids)
    frames={}
    for k,grid in zip(phases,grids):
        signature=tuple(native_id(product.coords[n-1]) for n in grid if n)
        frames.setdefault(signature,(k,next(i for i,id in enumerate(grid) if id)))
    result=[]
    for n in range(start,stop):
        p=plan.pose(n);items=list(product.product_objects(p))
        signature=tuple(native_id([int(re.search(r"Props(\d+)",f)[1]),*t[6:10]]) for f,t in items)
        k,i=frames[signature];x,y,w,h,a=items[0][1][:5]
        dx=((i%8+.5)-4)*w;dy=((i//8+.5)-2)*h
        cx=x+w/2-math.cos(a)*dx-math.sin(a)*dy;cy=y+h/2+math.sin(a)*dx-math.cos(a)*dy
        t=plan.legacy_time(n,5.45,19.45,.75,3.95);z=.94+.037*film.ease((t-.75)/2.3)
        ox,oy=480-905*z,365-360*z
        phase=plan.opening_motion(n) if n>=plan.OPEN_TEAR_FRAME else p
        if phase>168:
            def f(q):
                beat=q/(30*60/128)
                return 783+14*math.sin(beat*.23),362+6*math.cos(beat*.44)
            lw,ly=f(p);cw,ny=f(phase);ratio=cw/lw
            ox+=z*904*(1-ratio);oy+=z*(ny-ly*ratio);z*=ratio
        result.append([k,ox+cx*z,oy+cy*z,w*8*z,h*4*z,a,1 if t<1.55 else 0])
    return result

def copy_plate(loc):
    catalog=json.loads((ROOT/"scripts/commercial_locales"/(loc+".json")).read_text())["screen"] if loc!="enUS" else {}
    original=setdesign.ft
    face=lambda kind,size:font(loc,"crest" if kind in ("roman","headline") else "mono" if kind=="tape" else "sans",size)
    im=Image.new("RGBA",(960,720));size=92
    if loc in ("zhCN","zhTW","koKR","ruRU"):
        while original("headline",size).getlength("ChocolateBars")>728:size-=1
    setdesign.title(im,"ChocolateBars",480,57,size,True)
    if loc in ("zhCN","zhTW","koKR","ruRU"):setdesign.ft=face
    s="Action bars for World of Warcraft"
    setdesign.write(im,(480,170),catalog.get(s,s),27,"roman")
    headline=sprite(loc+"Copy",im,0,0,1,0)
    im=Image.new("RGBA",(960,720))
    setdesign.write(im,(855,79),catalog.get("CH  99","CH  99"),24,"tape","#96e0a7",shadow=True)
    channel=sprite(loc+"Channel",im,0,0,1,0)
    setdesign.ft=original
    return headline,channel

def lua(v):
    if isinstance(v,dict):return "{"+",".join("["+lua(k)+"]="+lua(x) for k,x in v.items())+"}"
    if isinstance(v,(list,tuple)):return "{"+",".join(map(lua,v))+"}"
    if isinstance(v,str):return json.dumps(v,ensure_ascii=False)
    if isinstance(v,int):return str(v)
    return format(v,".8g")

def extract_soundtrack(locale):
    media = ROOT / "Media/LoginAnnouncements"
    if locale != "enUS":
        media = media / "Locales" / locale
    score, = (media / "CommercialAudio").glob("*-6-CommercialScore.ogg")
    folder = OUT / "Audio"
    folder.mkdir(exist_ok=True)
    subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", "-i", str(score),
                    "-af", f"atrim=start={start/60}:end={stop/60},asetpts=PTS-STARTPTS",
                    "-c:a", "libvorbis", "-q:a", "4", str(folder / (locale + ".ogg"))],check=True)

def make():
    bare,closed,en,stages=capture("enUS")
    camera=camera_track(stages)
    used=sorted({c[0] for c in camera})
    poses={};languages={};geometries={}
    board=[baseplate(bare,"Bare"),baseplate(closed,"Closed")]
    scene=setdesign.stage("wine",True).copy();scene.alpha_composite(setdesign.shelf_lights())
    setdesign.diskshadow(scene,477,530,343,26,129)
    back=sprite("Set",scene,0,0,1,0,True)
    for k in used:
        rows=[]
        broken=k==-1 or stages[k][1]
        rows.append(board[0 if broken else 1])
        for v in sorted(en[k],key=lambda r:("shell","seal","stock","ink","foil","stamp").index(r[1])):
            level,kind,name,mask,*coord=v
            if kind in ("ink","stamp"):continue
            x,y,w,h,u,r,t,b,alpha=map(float,coord)
            if min(w,h)<.08 or alpha<.001:continue
            tex,uv=stock_asset(name,mask,(u,r,t,b),w,h)
            rows.append([{"shell":3,"seal":4,"stock":5,"foil":7}[kind],tex,x,y,w,h,*uv,alpha])
        poses[k]=rows
    for loc in LOCALES:
        extract_soundtrack(loc)
        bare,closed,raw,check=capture(loc)
        assert check==stages
        if loc in ("ruRU","koKR","zhCN","zhTW"):
            original=paint.font;paint.font=lambda n,kind="sans":font(loc,"sans",n)
        heads=[headers(bare,loc,"BareTitle",2),headers(closed,loc,"WrapTitle",9)]
        if loc in ("ruRU","koKR","zhCN","zhTW"):paint.font=original
        regs={};transforms={}
        for kind in ("ink","stamp"):
            entries=[v for k in used for v in raw[k] if v[1]==kind]
            names={v[2] for v in entries};assert len(names)==1
            regs[kind],transforms[kind]=local_print(names.pop(),entries,loc+kind.title())
        geometry={}
        for k in used:
            assert [(x[1:2]+x[2:]) for x in raw[k] if x[1] not in ("ink","stamp")]==[x[1:] for x in en[k] if x[1] not in ("ink","stamp")]
            pieces=[]
            for v in raw[k]:
                if v[1] not in ("ink","stamp"):continue
                _,kind,name,mask,*vals=v;x,y,w,h,u,r,t,b,alpha=map(float,vals)
                if min(w,h)<.08 or alpha<.001:continue
                assert mask=="-"
                su,du,sv,dv=transforms[kind]
                pieces.append([6 if kind=="ink" else 8,kind,x,y,w,h,u*su+du,r*su+du,t*sv+dv,b*sv+dv,alpha])
            geometry[k]=pieces
        signature=hashlib.sha256(lua(geometry).encode()).hexdigest()[:12]
        geometries.setdefault(signature,geometry)
        copy,channel=copy_plate(loc)
        languages[loc]={"geo":signature,"ink":regs["ink"],"stamp":regs["stamp"],"headers":heads,"copy":copy,"channel":channel}
    d={"camera":camera,"poses":poses,"geometry":geometries,"broken":{k:int(k==-1 or stages[k][1]) for k in used},"locales":languages,"background":back,"assets":assets}
    (WORK/"scene.json").write_text(json.dumps(d,ensure_ascii=False))
    (OUT/"Scene.lua").write_text("local _, P = ...\nP.sharedOpening="+lua(d)+"\n")
    print(len(camera),"frames;",len(poses),"native poses;",len(geometries),"print geometries;",len(assets),"textures")

if __name__=="__main__":make()

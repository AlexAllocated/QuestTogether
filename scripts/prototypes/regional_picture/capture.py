"""Capture the editable regional commercial as reusable artwork and camera poses."""
from functools import lru_cache
from pathlib import Path
import hashlib, json, math, os, sys
from PIL import Image

ROOT=Path.cwd()
WORK=ROOT/".local/commercial-localization"
locale=sys.argv[1]
out=ROOT/".local/promo-visuals/capture"/locale
out.mkdir(exist_ok=True,parents=True)
studio=os.environ["QT_CUT"]
sys.path.insert(0,str(WORK))
# Install the approved regional fonts, spell names, artwork and ad copy in the studio.
# Skip the external video writer; this capture reuses the same scene constructors.
edit=(WORK/"full_film.py").read_text()
edit=edit[:edit.index("import fcntl")]+edit[edit.index("os.environ['QT_PRODUCT_ART']"):edit.index("scenes=tour.prepare(loc)")]
scope={"__file__":str(WORK/"full_film.py"),"__name__":"regional_studio"}
if locale != "enUS":
    exec(compile(edit,scope["__file__"],"exec"),scope)
import plan, render, film, product, tour, rapid_flavors
from spot import pose_at
sys.path.insert(0,str(ROOT/"scripts/prototypes/shared_opening"))
os.chdir(ROOT)
import compare_opening as peel
peel.ADDON=ROOT/'.local/shared-opening/QuestTogetherPeelLab'
# Restore the root for the pilot's local geometry and texture paths.
os.chdir(os.environ["CB_REPO"])
flavors=tour.prepare(locale) if locale!="enUS" else [rapid_flavors.wrapper_scene(i) for i in range(24)]

images={}; saved={}; frames=[]; switches=[]
def image(key, producer):
    if key not in images:
        im=producer().convert("RGBA")
        digest=hashlib.sha256(bytes(str(im.size),"ascii")+im.tobytes()).hexdigest()
        if digest not in saved:
            saved[digest]=len(saved)+1
            im.save(out/(str(saved[digest])+".png"),compress_level=1)
        images[key]=(saved[digest],*im.size)
    return images[key]

def op(im,x=0,y=0,w=None,h=None,angle=0,a=1,r=1,g=1,b=1):
    id,iw,ih=im
    return [id,*[round(float(v),5) for v in (x,y,w if w is not None else iw,h if h is not None else ih,angle,a,r,g,b)]]

def background(t,p,kind):
    original=film.layer
    film.layer=lambda *args:None
    try:return film.open_shot(t,p) if kind=="open" else film.snap_shot(t,p)
    finally:film.layer=original

def map_copy(n,p):
    original=film.map_shot
    film.map_shot=lambda *args:Image.new("RGBA",(960,720))
    try:return render.map_demo(n,p)
    finally:film.map_shot=original

def monitor(p,shift):
    im=film.monitor_base(shift).copy()
    product.layer(p,im,.452,(196,101));im.alpha_composite(film.glass())
    return im

def snap_art(p):
    # Fixed coordinates let every locale share the unaffected keys through a moving camera.
    im=Image.new("RGBA",(1088,440))
    product.layer(p,im,.85,(0,-157))
    return im

def snap_objects(p,z,ox,oy):
    objects=[]
    for file, values in product.product_objects(p):
        x,y,w,h,rot,a,u,v,t,b,r,g,blue=values
        if a<=.001:continue
        def crop():
            atlas=product.atlas(file)
            uv=(round(u*atlas.width),round(t*atlas.height),round(v*atlas.width),round(b*atlas.height))
            src=atlas.crop(uv)
            # The original studio stores these sprites at double display resolution.
            ratio=min(1,440/src.width)
            if ratio<1:src=src.resize((round(src.width*ratio),max(1,round(src.height*ratio))),Image.Resampling.LANCZOS)
            return src
        asset=image(("sprite",file,u,v,t,b),crop)
        objects.append(op(asset,ox+x*z,oy+y*z,w*z,h*z,rot,a,r,g,blue))
    return objects

def stance(frame):
    state=(frame/60>=plan.LINES['bear']+2.93,frame/60>=plan.LINES['bear']+5.27)
    return image(("stance",*state),lambda:render.stance(frame))
def pack(slot):return image(("pack",slot),lambda:flavors[slot])
def end(legal):return image(("end",legal),lambda:render.original_endcard(legal))

for n in range(2710):
    p=plan.pose(n); at=n/60;wipe=0
    if p<0: ops=[op(image("credit", render.opening))]
    elif p<169:
        step=n-181
        cam=peel.SCENE["camera"][step];phase,cx,cy,w,h,angle,channel=cam
        bg=image(("open",channel),lambda:background(plan.legacy_time(n,5.45,19.45,.75,3.95),p,"open"))
        board=image(("phase",phase),lambda:peel.board(locale,phase))
        ops=[op(bg),op(board,cx-w/2,cy-h/2,w,h,angle)]
    elif p<338:
        t=plan.legacy_time(n,19.45,42,3.95,9.55)
        shift=254<=p<287 or 313<=p<327
        data=image(("monitor",p),lambda:monitor(p,shift))
        progress=film.ease((max(5.56,t)-5.30)/1.44)
        z=1+.28*progress;cy=max(360/z,min(720-360/z,360-82*progress))
        ox=480-480*z;oy=360-cy*z
        state=(at>=10.90,at>=12.56,p<239,p<254,shift)
        extra=image(("crt-type",state),lambda:map_copy(n,p))
        ops=[op(data,ox,oy,960*z,720*z),op(extra)]
    elif n<plan.STOP:
        base=round(9.55*60)+n-plan.START
        if n-plan.START<9:
            ops=[op(image(("cut",n),lambda:film.frame(base)))]
        else:
            t=base/60;p=pose_at(t)
            name=next((v for k,v in [(718,"Base"),(706,"Alt"),(689,"Ctrl"),(663,"Shift"),(576,"Base"),(562,"Shift"),(537,"Base"),(503,"Shift"),(486,"Base")] if p>=k),None)
            bg=image(("snap",name),lambda:background(t,p,"snap"))
            close=.27*film.ease((t-11.65)/.75)*(1-film.ease((t-14.65)/.70))
            z=.775+.055*film.ease((t-10)/3)+close;ox=480-640*z;oy=363-416*z
            ops=[op(bg)]
            if p<450:
                data=image(("snap-art",p),lambda:snap_art(p))
                ops.append(op(data,ox,oy+157*z/.85,1088*z/.85,440*z/.85))
            else:ops.extend(snap_objects(p,z,ox,oy))
    elif p<872:ops=[op(stance(n))]
    elif n<plan.TOUR_FRAMES[-1]+rapid_flavors.CLOSING_SWIPE_TICKS:
        final=n>=plan.TOUR_FRAMES[-1]
        slot=24 if final else plan.tour_slot(n)
        age=n-plan.TOUR_FRAMES[slot]
        length=rapid_flavors.CLOSING_SWIPE_TICKS if final else rapid_flavors.swipe_ticks(slot)
        incoming=end(False) if final else pack(slot)
        ops=[op(incoming)]
        if age<length:
            outgoing=stance(plan.TOUR_FRAMES[0]-1) if slot==0 else pack(slot-1)
            q=(age+.5)/length
            wipe=round(.75*(-170+1640*(q*q*(3-2*q))),3)
            ops=[op(outgoing),op(incoming)]
    else:ops=[op(end(n>=2709))]
    if not frames or frames[-1][1:]!=[wipe,ops]:frames.append([n,wipe,ops])
(out/'frames.json').write_text(json.dumps(frames,separators=(',',':')))
print(locale,len(saved),"unique images,",len(frames),"picture changes",flush=True)

"""Compare the pilot's actual WoW textures and geometry against the full-frame dub."""
from functools import lru_cache
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import argparse
import json
import math
import re
import subprocess

WORK = Path(".local/shared-opening")
ADDON = WORK / "QuestTogetherPeelLab"
SCENE = json.loads((WORK / "scene.json").read_text())
QA = WORK / "qa"
QA.mkdir(exist_ok=True)
START = 181

@lru_cache(maxsize=70)
def texture(name):
    with Image.open(ADDON / "Art" / (name + ".blp")) as source:
        return source.convert("RGBA")

def paste(canvas, op, extent, language):
    z, name, x, y, w, h, u, r, t, b, alpha = op
    atlas = texture(language.get(name, name))
    l, top, edge, bottom = extent(x, y, w, h)
    if edge <= l or bottom <= top:
        return
    box = (round(u*atlas.width),round(t*atlas.height),round(r*atlas.width),round(b*atlas.height))
    if box[2] <= box[0] or box[3] <= box[1]:
        return
    img = atlas.resize((edge-l,bottom-top),Image.Resampling.LANCZOS,box)
    if alpha < 1:
        img.putalpha(img.getchannel("A").point(lambda a:round(a*alpha)))
    canvas.alpha_composite(img,(l,top))

def plain(x,y,w,h):
    return round(x),round(y),round(x+w),round(y+h)

def native(x,y,w,h):
    return plain(12+(124+3*x)*783/1785,12+(159+3*y)*317/723,3*w*783/1785,3*h*317/723)

@lru_cache(maxsize=10)
def board(locale, phase):
    code = str(phase)
    language = SCENE["locales"][locale]
    ops = [*SCENE["poses"][code], *SCENE["geometry"][language["geo"]][code],
           language["headers"][0 if SCENE["broken"][code] else 1]]
    result = Image.new("RGBA",(807,341))
    for op in sorted(ops,key=lambda r:r[0]):
        paste(result,op,native,language)
    return result

@lru_cache(maxsize=3)
def stage(locale, channel):
    result = Image.new("RGBA",(960,720))
    language=SCENE["locales"][locale]
    paste(result,SCENE["background"],plain,language)
    paste(result,language["copy"],plain,language)
    if channel:
        paste(result,language["channel"],plain,language)
    return result

def draw(locale, frame):
    phase,cx,cy,w,h,rotation,channel = SCENE["camera"][frame]
    result = stage(locale,channel).copy()
    prop = board(locale,phase).resize((round(w),round(h)),Image.Resampling.LANCZOS)
    prop = prop.rotate(math.degrees(rotation),Image.Resampling.BICUBIC,expand=True)
    result.alpha_composite(prop,(round(cx-prop.width/2),round(cy-prop.height/2)))
    return result.convert("RGB")

def compare(locale):
    ref=Path(".local/commercial-localization")/("film-"+locale+".mp4")
    count=len(SCENE["camera"])
    src=subprocess.Popen(["ffmpeg","-loglevel","error","-i",str(ref),"-vf",f"trim=start_frame={START}:end_frame={START+count}","-an","-f","rawvideo","-pix_fmt","rgb24","-"],stdout=subprocess.PIPE)
    out=QA/(locale+"-comparison.mp4")
    dst=subprocess.Popen(["ffmpeg","-y","-loglevel","error","-f","rawvideo","-pix_fmt","rgb24","-s","1200x492","-r","60","-i","-","-i",str(ADDON/"Audio"/(locale+".ogg")),"-c:v","libx264","-crf","17","-preset","veryfast","-pix_fmt","yuv420p","-c:a","aac","-b:a","192k","-movflags","+faststart",str(out)],stdin=subprocess.PIPE)
    base=Image.new("RGB",(1200,492),"#211a1b")
    pen=ImageDraw.Draw(base)
    f=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",20)
    for x,title in ((300,"Existing commercial"),(900,"Shared-art prototype")):
        pen.text((x,470),title,anchor="mm",font=f,fill="#fff4e4")
    checks=[]
    for frame in range(count):
        buf=src.stdout.read(960*720*3)
        if len(buf)!=960*720*3:raise RuntimeError("Reference ended early")
        previous=Image.frombytes("RGB",(960,720),buf)
        new=draw(locale,frame)
        canvas=base.copy()
        for x,im in ((0,previous),(600,new)):
            canvas.paste(im.resize((600,450),Image.Resampling.LANCZOS),(x,0))
        dst.stdin.write(canvas.tobytes())
        if frame in (0,79,125,172,296):
            checks.append(canvas.resize((768,315),Image.Resampling.LANCZOS))
    dst.stdin.close();src.stdout.close()
    if dst.wait() or src.wait():raise RuntimeError("Failed comparison encode")
    sheet=Image.new("RGB",(768,315*len(checks)))
    for i,im in enumerate(checks):sheet.paste(im,(0,i*315))
    sheet.save(QA/(locale+"-checks.jpg"),quality=90)

def footprint():
    manifests = [Path("NewsCommercialFilm.lua"),*Path("CommercialLocales").glob("*.lua")]
    per_language = {}
    for path in manifests:
        txt=path.read_text()
        film=txt.split("tracks={",1)[1].split("}}",1)[0]
        cell=int(re.search(r"\bcell=(\d+)",txt)[1])
        referenced=set()
        for track in re.findall(r"^\s*\{([0-9,]+)\}",film,re.M):
            values=[int(i) for i in track.split(",")]
            held=None
            for frame, atlas_id in zip(values[::2],values[1::2]):
                if frame<=START:held=atlas_id
                if START<=frame<START+len(SCENE["camera"]):referenced.add(atlas_id)
            if held is not None:referenced.add(held)
        assert len(referenced)>192
        per_language[path.stem]=len(referenced)*cell*cell//2
    picture=sum(p.stat().st_size for p in (ADDON/"Art").glob("*.blp")) + (ADDON/"Scene.lua").stat().st_size + (ADDON/"Player.lua").stat().st_size
    audio=sum(p.stat().st_size for p in (ADDON/"Audio").glob("*.ogg"))
    print(json.dumps(dict(referenced_cells_bytes=per_language,total_prior=sum(per_language.values()),shared_picture=picture,all_audio=audio),indent=2))

if __name__ == "__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("locale",nargs="?")
    opts=parser.parse_args()
    if opts.locale:compare(opts.locale)
    footprint()

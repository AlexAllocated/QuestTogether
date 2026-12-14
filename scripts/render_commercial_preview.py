"""Cut the approved HD picture to the same score cues as QT's scene player."""
import argparse
import json
from pathlib import Path
import subprocess

from commercial_cues import DURATION, picture_frame

FPS = 60
def render(source, soundtrack, destination):
    source_info=json.loads(subprocess.check_output(["ffprobe","-v","error","-select_streams","v:0",
        "-show_entries","stream=width,height,nb_frames,r_frame_rate","-of","json",str(source)]))["streams"][0]
    w,h=source_info["width"],source_info["height"]
    if (w,h,source_info["r_frame_rate"],int(source_info["nb_frames"]))!=(1920,1080,"30/1",1110):
        raise ValueError("Expected the 1110-frame HD QuestTogether promo with the original six-frame credit")
    size=w*h*3//2
    frames=round(DURATION*FPS)
    # Decode only the approved picture plates. The old soundtrack never
    # enters the edit. The full author card is the first plate of the source.
    decoder=["ffmpeg","-nostdin","-v","error","-threads","3","-i",str(source),"-map","0:v:0","-pix_fmt","yuv420p","-f","rawvideo","pipe:1"]
    encoder=["ffmpeg","-y","-v","error","-f","rawvideo","-pix_fmt","yuv420p","-s",f"{w}x{h}","-r",str(FPS),"-color_range","tv","-colorspace","bt709","-color_trc","bt709","-color_primaries","bt709","-i","pipe:0",
        "-i",str(soundtrack),"-map","0:v","-map","1:a","-c:v","libx264","-threads","6","-crf","16","-preset","fast",
        "-colorspace","bt709","-color_trc","bt709","-color_primaries","bt709","-c:a","aac","-b:a","256k","-movflags","+faststart",str(destination)]
    with subprocess.Popen(decoder,stdout=subprocess.PIPE) as dec, subprocess.Popen(encoder,stdin=subprocess.PIPE) as enc:
        index=-1
        try:
            for tick in range(frames):
                pose=picture_frame(tick/FPS)
                needed=0 if pose<0 else 6+pose
                while index<needed:
                    data=dec.stdout.read(size)
                    if len(data)!=size: raise RuntimeError(f"Missing source frame {needed}")
                    index+=1
                enc.stdin.write(data)
        finally:
            enc.stdin.close()
            dec.stdout.close()
        if enc.wait() or dec.wait(): raise RuntimeError("HD export failed")

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    for name in ("source","soundtrack","destination"): parser.add_argument(name,type=Path)
    args=parser.parse_args()
    render(args.source,args.soundtrack,args.destination)

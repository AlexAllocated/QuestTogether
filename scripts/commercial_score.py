"""Render the original ChocolateBars 1960s surf-pop jingle and its synchronized Foley."""
import argparse
import ctypes as C
from ctypes.util import find_library
import json
import math
import struct
from pathlib import Path
import random
import subprocess
import tempfile
import wave

from commercial_cues import BEAT, CUES, DURATION, INTRO

RATE = 48000
# An original sixteen-bar surf-pop spot in A, followed by the final logo chord.
# Each guitar phrase has room after the hook for the wrapper or the band to answer.
HARMONY = {
    "A": (45, (57, 61, 64)), "A7": (45, (55, 61, 64)),
    "D": (38, (57, 62, 66)), "E": (40, (56, 59, 64)),
    "E7": (40, (56, 59, 62)), "F#m": (42, (57, 61, 66)),
    "B7": (47, (57, 63, 66)),
}
CHANGES = [
    ("A", "A"), ("D", "E"), ("A", "A"), ("F#m", "F#m"),
    ("D", "E"), ("A", "A7"), ("D", "D"), ("A", "A"),
    ("B7", "B7"), ("E", "E7"), ("F#m", "F#m"), ("D", "D"),
    ("E", "E7"), ("A", "F#m"), ("D", "E"), ("A", "E7"),
]
# (onset in quarter notes, pitch, length). The low strings answer the high
# hook in the Tartarus shot. Slow and short Shift presses get the same riff.
LEAD = [
    [(0,69,.70),(1,64,.28),(1.5,66,.28),(2,69,.73),(3.25,73,.31),(3.75,71,.22)],
    [(0,69,.77),(1,66,.31),(1.5,62,.29),(2,64,.42),(2.75,68,.68)],
    [(0,69,.66),(1.25,64,.25),(1.75,66,.21),(2,69,.81),(3,73,.36),(3.5,71,.30)],
    [(0,69,.40),(1,78,.70),(2.5,73,.43),(3.25,69,.53)],
    [(.5,66,.60),(1.75,73,.43),(2.75,71,.36),(3.5,68,.35)],
    [(0,69,.70),(1.5,64,.28),(2,67,.48),(3,69,.25),(3.5,73,.35)],
    [(0,74,.57),(1.25,69,.33),(2.5,66,.56),(3.5,73,.40)],
    [(0,69,.75),(1.5,66,.60),(2.75,73,.43),(3.75,71,.22)],
    [(0,71,.60),(.75,66,.22),(1.25,69,.36),(2,75,.66),(3.5,78,.36)],
    [(.5,76,.60),(1.75,74,.39),(2.5,71,.45),(3.25,68,.48)],
    [(0,54,.33),(.5,54,.18),(1,57,.39),(1.75,61,.18),(2,66,.55),(3,64,.55)],
    [(0,62,.42),(.75,57,.21),(1.25,62,.30),(2,66,.75),(3,69,.55)],
    [(0,68,.60),(1,64,.34),(1.5,68,.25),(2,71,.60),(3,74,.40),(3.5,76,.33)],
    [(0,76,.72),(1,73,.29),(1.5,69,.32),(2,73,.68),(3,69,.30),(3.5,66,.31)],
    [(0,74,.65),(1,69,.31),(1.5,66,.28),(2,71,.68),(3,68,.36),(3.5,64,.30)],
    [(0,69,.72),(1,64,.28),(1.5,66,.28),(2,68,.62),(3,71,.32),(3.5,76,.38)],
]

def notes():
    rng = random.Random(1963)
    events = []

    def note(channel, beat, pitch, length, velocity, humanize=False):
        time = INTRO + beat * BEAT
        if humanize:
            time += rng.uniform(-.005, .006)
        start = max(0, round(time * RATE))
        finish = round((time + length * BEAT) * RATE)
        events.extend(((start, 1, channel, pitch, velocity), (finish, 0, channel, pitch, 0)))

    def lead_bend(beat, semitones):
        value = round(8192 + 4096 * semitones)
        events.append((round((INTRO + beat * BEAT) * RATE), 2, 0, value, 0))

    # A bent pickup over the author's card, then the band arrives on frame 45.
    for beat, pitch in [(-1.5, 57), (-1, 61), (-.5, 64)]:
        note(0, beat, pitch, .44, 95)
    for beat, bend in [(-1.5, -.7), (-1.34, -.24), (-1.18, 0)]:
        lead_bend(beat, bend)

    for bar, (left, right) in enumerate(CHANGES):
        at = 4 * bar
        for j, (offset, pitch, length) in enumerate(LEAD[bar]):
            note(0, at + offset, pitch, length, 102 if j == 0 else 90 + (j % 3) * 3)

        for half, name in enumerate((left, right)):
            t = at + half * 2
            root, chord = HARMONY[name]
            # A picked electric bass and palm-muted rhythm guitar in straight
            # eighths give the whole piece a backbeat even when the lead rests.
            for off, pitch, length in [(0, root, .67), (.75, root, .18), (1, root+7, .40), (1.5, root+12, .28)]:
                note(2, t+off, pitch, length, 91 if off == 0 else 78, True)
            for off, pitch in [(0, root+12), (.5, root+19), (1, root+12), (1.5, root+19)]:
                note(3, t+off, pitch, .19, 73 if off == 0 else 60, True)
            # The combo organ takes the offbeats in the snaps, then sustains
            # under the low guitar for the two Tartarus refills.
            if 5 <= bar < 10 or 13 <= bar < 16:
                for pitch in chord:
                    note(1, t+1.5, pitch+12, .29, 73, True)
            elif 10 <= bar < 13:
                for pitch in chord:
                    note(1, t+.5, pitch+12, 1.06, 64, True)

        for i in range(4):
            note(9, at+i, 42, .16, 62 if i % 2 == 0 else 53, True)
            note(9, at+i+.5, 54 if bar >= 2 else 42, .14, 58 if bar >= 2 else 40, True)
            if i % 2 == 0:
                note(9, at+i, 36, .20, 85 if i == 0 else 73, True)
            else:
                note(9, at+i, 38, .20, 83, True)
                if bar >= 2:
                    note(9, at+i+.027, 39, .17, 73, True)
        if bar in (4, 9, 12, 14):
            for off, pitch, velocity in [(3.5, 48, 70), (3.75, 45, 79)]:
                note(9, at+off, pitch, .16, velocity)
        if bar in (1, 5, 11, 13):
            # A low baritone-sax reply makes the spaces between the peels count.
            for off, pitch in [(2.5, HARMONY[right][0]+12), (3.5, HARMONY[right][0]+19)]:
                note(4, at+off, pitch, .27, 76, True)

    # A picked slide into an A6 logo sting, with a full measure for the decay.
    for beat, bend in [(63.5, -.65), (63.68, -.3), (63.82, 0)]:
        lead_bend(beat, bend)
    for i, pitch in enumerate((57, 64, 69, 73, 78)):
        note(0, 64+i*.016, pitch, 2.4, 92-i*3)
    for pitch in (61, 64, 66, 69):
        note(1, 64, pitch, 1.65, 64, True)
    note(2, 64, 45, 2.3, 96)
    note(9, 64, 36, .25, 90)
    note(9, 64, 49, .65, 56)
    return sorted(events)

def render_music(soundfont, output, channels):
    lib=C.CDLL(find_library("fluidsynth"))
    ptr=C.c_void_p; integer=C.c_int
    def bind(name, result, *types):
        fn=getattr(lib,name); fn.restype=result; fn.argtypes=list(types); return fn
    new_settings=bind("new_fluid_settings",ptr)
    settings=new_settings()
    bind("fluid_settings_setnum",integer,ptr,C.c_char_p,C.c_double)(settings,b"synth.sample-rate",RATE)
    synth=bind("new_fluid_synth",ptr,ptr)(settings)
    try:
        font=bind("fluid_synth_sfload",integer,ptr,C.c_char_p,integer)(synth,str(soundfont).encode(),1)
        if font<0: raise ValueError(f"Could not load {soundfont}")
        select=bind("fluid_synth_program_select",integer,ptr,integer,integer,integer,integer)
        cc=bind("fluid_synth_cc",integer,ptr,integer,integer,integer)
        for channel,program,volume,pan in [(0,27,114,64),(1,16,79,78),(2,34,106,64),(3,28,89,50),(4,67,82,69),(9,0,101,64)]:
            if select(synth,channel,font,128 if channel==9 else 0,program)<0: raise ValueError(program)
            for control,value in [(7,volume),(10,pan),(91,0 if channel in (0,2) else 14),(93,0)]:
                cc(synth,channel,control,value)
        on=bind("fluid_synth_noteon",integer,ptr,integer,integer,integer)
        off=bind("fluid_synth_noteoff",integer,ptr,integer,integer)
        bend=bind("fluid_synth_pitch_bend",integer,ptr,integer,integer)
        render=bind("fluid_synth_write_s16",integer,ptr,integer,ptr,integer,integer,ptr,integer,integer)
        with wave.open(str(output),"wb") as wav:
            wav.setparams((2,2,RATE,0,"NONE","not compressed"))
            cursor=0
            for pos,attack,ch,key,vel in notes()+[(round(DURATION*RATE),0,-1,0,0)]:
                if pos>cursor:
                    count=pos-cursor; samples=(C.c_short*(2*count))()
                    if render(synth,count,samples,0,2,samples,1,2)!=0: raise RuntimeError("Audio render failed")
                    wav.writeframesraw(bytes(samples)); cursor=pos
                if ch in channels:
                    if attack == 2: bend(synth,ch,key)
                    elif attack == 1: on(synth,ch,key,vel)
                    else: off(synth,ch,key)
    finally:
        bind("delete_fluid_synth",None,ptr)(synth)
        bind("delete_fluid_settings",None,ptr)(settings)

def spring_response(output):
    """Two slightly different dispersive returns, blended with the dry amp."""
    sides = []
    size = round(1.15 * RATE)
    for side in (0, 1):
        wet = [0.0] * size
        # The two springs have different round-trip times. Light damping on
        # each trip makes the pick attack splash and the chord tail darken.
        for period, decay in [(.037+side*.0017, .68), (.056-side*.0021, .72)]:
            trip = 1
            while round(trip*period*RATE) < size:
                wet[round(trip*period*RATE)] += (-decay)**(trip-1)
                trip += 1
        # All-pass stages smear each reflection according to frequency. These
        # short delays give a spring its chirp without repeating the melody.
        for lag, coeff in [(7,.64), (13,.62), (23,.69), (29,.72), (37,.69), (41,.65)]:
            delayed = [0.0] * size
            for i,x in enumerate(wet):
                delayed[i] = -coeff*x
                if i >= lag:
                    delayed[i] += wet[i-lag] + coeff*delayed[i-lag]
            wet = delayed
        bass = treble = 0.0
        for i,x in enumerate(wet):
            bass += .045*(x-bass)
            treble += .30*(x-bass-treble)
            wet[i] = treble
        gain = .24 / math.sqrt(sum(x*x for x in wet))
        taps = [round(32767 * x * gain) for x in wet]
        taps[0] = round(.78*32767)
        sides.append(taps)
    with wave.open(str(output),"wb") as wav:
        wav.setparams((2,2,RATE,0,"NONE","not compressed"))
        wav.writeframes(b"".join(struct.pack("<hh", left, right) for left,right in zip(*sides)))


def mix(checkout, soundfont, output):
    effects = {"tear":("WrapperTear-Paper01.ogg",.80),"swipe":("WrapperTear-Paper01.ogg",.50),
               "break":("BarBreak-Foley01.ogg",1.15),"join":("BarJoin-Foley02.ogg",1.15)}
    with tempfile.TemporaryDirectory() as temp:
        bed=Path(temp)/"band.wav"; raw=Path(temp)/"mix.wav"
        guitar=Path(temp)/"guitar.wav"; spring=Path(temp)/"spring.wav"
        render_music(soundfont, bed, {1,2,3,4,9})
        render_music(soundfont, guitar, {0})
        spring_response(spring)
        args=["ffmpeg","-v","error","-y","-i",str(bed),"-i",str(guitar),"-i",str(spring)]
        filters=["[0:a]volume=3.7[band]",
                 "[1:a]highpass=f=95,equalizer=f=2450:t=o:w=1:g=2,lowpass=f=7600[amp]",
                 "[amp][2:a]afir=irnorm=-1:minp=256:maxp=2048,volume=4.1[lead]"]
        stems=["[band]", "[lead]"]
        for idx,(name,(filename,gain)) in enumerate(effects.items(),3):
            hits=[beat for beat,_,cue in CUES if cue==name]
            args+=["-i",str(checkout/"Media"/filename)]
            trim="atrim=start=0.265:duration=0.22,asetpts=PTS-STARTPTS,afade=t=in:d=0.01,afade=t=out:st=0.14:d=0.08," if name=="swipe" else ""
            names=[f"{name}{i}" for i in range(len(hits))]
            filters.append(f"[{idx}:a]aresample={RATE},{trim}volume={gain},asplit={len(hits)}"+"".join(f"[{n}]" for n in names))
            for beat,n in zip(hits,names):
                delay=round((INTRO+beat*BEAT)*RATE)
                filters.append(f"[{n}]adelay={delay}S:all=1[{n}hit]")
                stems.append(f"[{n}hit]")
        filters.append("".join(stems)+f"amix=inputs={len(stems)}:normalize=0,atrim=duration={DURATION}[mix]")
        subprocess.run(args+["-filter_complex",";".join(filters),"-map","[mix]","-c:a","pcm_f32le",str(raw)],check=True)
        # Apply one constant mastering gain to the entire performance.
        result=subprocess.run(["ffmpeg","-hide_banner","-i",str(raw),"-af","loudnorm=print_format=json","-f","null","-"],capture_output=True,text=True,check=True)
        stats=json.JSONDecoder().raw_decode(result.stderr[result.stderr.rfind("{"):])[0]
        gain=min(-15-float(stats["input_i"]),-1.5-float(stats["input_tp"]))
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(raw),"-af",f"volume={gain}dB","-c:a","pcm_s24le",str(output)],check=True)

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    for arg in ("chocolatebars","soundfont","output"): parser.add_argument(arg,type=Path)
    args=parser.parse_args()
    mix(args.chocolatebars,args.soundfont,args.output)

"""Generate original, deterministic training cues; no borrowed game audio."""
import math
from pathlib import Path
import random
import struct
import wave

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art'/'audio';OUT.mkdir(exist_ok=True)
RATE=22050
TAU=math.tau
for name,duration in [('charge',.14),('swing',.22),('board_hit',.26),('success',.7)]:
    rng=random.Random(42)
    samples=[]
    low=0
    for index in range(int(duration*RATE)):
        t=index/RATE
        low=.72*low+.28*rng.uniform(-1,1)
        if name=='charge': value=math.sin(TAU*t*(490+600*t))*math.sin(math.pi*t/duration)*.18
        elif name=='swing': value=low*math.sin(math.pi*t/duration)**2*.45
        elif name=='board_hit':
            # Dry crack, low body and a delayed splinter snap, all original synthesis.
            crack=rng.uniform(-1,1)*math.exp(-t*65)*.53
            body=math.sin(TAU*(115*t-70*t*t))*math.exp(-t*25)*.34
            splinter=rng.uniform(-1,1)*math.exp(-max(0,t-.035)*45)*.17 if t>=.035 else 0
            value=crack+body+splinter
        else:
            value=sum(math.sin(TAU*f*t)*math.exp(-t*5) for f in [523.25,659.25,783.99])*.1*min(1,t*70)
        samples.append(struct.pack('<h',int(max(-1,min(1,value))*32767)))
    with wave.open(str(OUT/(name+'.wav')),'wb') as output:
        output.setnchannels(1);output.setsampwidth(2);output.setframerate(RATE);output.writeframes(b''.join(samples))
    print('Created',name)

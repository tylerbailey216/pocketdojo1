"""Build an isolated native OpenBOR comparison from the shared 2D frames.

No native executable or borrowed game module is shipped in the Godot/web build.
PACK serialization follows the documented on-disk format; no packer code is copied.
"""
import argparse
import hashlib
import io
import json
from pathlib import Path
import shutil
import struct
import subprocess
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "experiments" / "openbor"
RUNTIME = ROOT / ".cache" / "openbor"

def write_pack(files, path):
    entries = []
    with path.open("wb") as stream:
        stream.write(b"PACK" + struct.pack("<I", 0))
        for name, data in sorted(files.items()):
            offset = stream.tell()
            stream.write(data)
            entries.append((name.encode("ascii") + b"\0", offset, len(data)))
        directory = stream.tell()
        for name, offset, size in entries:
            stream.write(struct.pack("<III", 12 + len(name), offset, size) + name)
        stream.write(struct.pack("<I", directory))

def read_pack(path):
    data = path.read_bytes()
    assert data[:8] == b"PACK\0\0\0\0"
    end = len(data)-4
    pointer = struct.unpack_from("<I", data, end)[0]
    result = {}
    while pointer < end:
        length, offset, size = struct.unpack_from("<III", data, pointer)
        assert length > 12 and pointer+length <= end and offset+size <= struct.unpack_from("<I", data, end)[0]
        name = data[pointer+12:pointer+length].rstrip(b"\0").decode("ascii")
        result[name] = data[offset:offset+size]
        pointer += length
    assert pointer == end
    return result

def model(name, kind):
    lines = [f"name {name}", f"type {kind}", "health 100", "speed 1.5" if kind == "player" else "speed 0.5", "atchain 1", "jumpheight 3", "jumpmove 1", "gfxshadow 0"]
    if kind == "enemy": lines += ["aggression 30"]
    for animation in ["idle", "walk", "pain", "fall", "rise", "jump", "block", "attack1"]:
        lines += [f"anim {animation}", "loop " + ("1" if animation in ["idle", "walk", "block"] else "0"),
                  "delay 5", "offset 184 480", "bbox 162 285 45 195", "drawmethod scale 0.5 0.5"]
        if animation == "attack1": lines += ["range 0 90"]
        frames = range(16) if animation == "attack1" else [0, 1] if animation in ["idle", "walk"] else [0]
        for frame in frames:
            if animation == "attack1" and frame == 6:
                lines += ["sound data/sounds/swing.wav"]
            lines += ["attack 214 358 46 40 12 0 0 0 8 20" if animation == "attack1" and frame in [8, 9] else "attack 0 0 0 0 0 0 0 0 0 0",
                      f"frame data/chars/strike_{frame:04d}.png"]
    return "\n".join(lines) + "\n"

def build():
    from PIL import Image
    RUNTIME.mkdir(parents=True, exist_ok=True)
    files = {p.relative_to(SOURCE).as_posix(): p.read_bytes() for p in (SOURCE/"data").rglob("*.txt")}
    files["data/chars/blue_guard.txt"] = model("BlueGuard", "player").encode()
    files["data/chars/mirror_coach.txt"] = model("MirrorCoach", "enemy").encode()
    # The pinned native loader requires indexed sprites. This is an engine-format
    # export from our illustrated key poses; Godot retains the RGBA images.
    palette = Image.open(ROOT/"art"/"training_2d"/"strike_0000.png").convert("RGB").quantize(colors=255)
    for frame in range(16):
        p = ROOT/"art"/"training_2d"/f"strike_{frame:04d}.png"
        rgba = Image.open(p).convert("RGBA")
        indexed = rgba.convert("RGB").quantize(palette=palette, dither=Image.Dither.NONE)
        output = Image.new("P",rgba.size)
        output.putpalette([0,0,0]+palette.getpalette()[:765])
        output.putdata([0 if alpha < 128 else color+1 for color,alpha in zip(indexed.getdata(),rgba.getchannel("A").getdata())])
        stream=io.BytesIO(); output.save(stream,format="PNG",transparency=0)
        files["data/chars/"+p.name] = stream.getvalue()
    bg = Image.open(ROOT/"art"/"arena"/"moon_dojo.png").convert("RGB").resize((640,480)).quantize(colors=256)
    stream=io.BytesIO(); bg.save(stream,format="PNG")
    files["data/bgs/moon_dojo.png"] = stream.getvalue()
    for name in ["logo", "title", "titleb", "loading", "loading2", "hiscore", "complete", "unlockbg", "select"]:
        files[f"data/bgs/{name}.png"] = stream.getvalue()
    from PIL import ImageDraw, ImageFont
    font_image=Image.new("P",(128,192),0)
    font_image.putpalette([0,0,0,240,245,255]+[0]*762)
    painter=ImageDraw.Draw(font_image)
    for code in range(32,127):
        painter.text(((code%16)*8,(code//16)*12),chr(code),fill=1,font=ImageFont.load_default(size=10))
    stream=io.BytesIO();font_image.save(stream,format="PNG",transparency=0)
    for name in ["font", "font2", "font3"]:
        files[f"data/sprites/{name}.png"] = stream.getvalue()
    for name in ["swing", "board_hit", "success", "charge"]:
        files[f"data/sounds/{name}.wav"] = (ROOT/"art"/"audio"/(name+".wav")).read_bytes()
    files["data/sounds/punch.wav"] = files["data/sounds/board_hit.wav"]
    path = RUNTIME/"PocketDojoMotionLab.pak"
    write_pack(files, path)
    assert read_pack(path) == files, "PACK round-trip failed"
    (RUNTIME/"module-manifest.json").write_text(json.dumps({
        "engine": "OpenBOR 4.0.7533", "shared_sprite_frames": 16, "art_pipeline": "2d_drawn_keyposes",
        "files": {name: hashlib.sha256(data).hexdigest() for name,data in files.items()},
    }, indent=2)+"\n")
    print(f"Built and verified {path} ({len(files)} files)")
    return path

def setup():
    lock=json.loads((SOURCE/"runtime.json").read_text())
    RUNTIME.mkdir(parents=True,exist_ok=True)
    archive=RUNTIME/"OpenBOR-v7533.rar"
    if not archive.exists(): urllib.request.urlretrieve(lock["archive_url"],archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest() != lock["sha256"]:
        raise RuntimeError("OpenBOR archive checksum does not match pinned release")
    subprocess.run(["tar","-xf",str(archive),"-C",str(RUNTIME)],check=True)
    shutil.copyfile(SOURCE/"LICENSE", RUNTIME/"OpenBOR-LICENSE.txt")
    print("Verified and extracted the pinned official OpenBOR release")

if __name__ == "__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("command",choices=["build","setup","launch","smoke"])
    args=parser.parse_args()
    if args.command == "setup": setup()
    else:
        module=build()
        if args.command == "launch":
            subprocess.Popen([str(RUNTIME/"OpenBOR.exe"),str(module)],cwd=RUNTIME)
        elif args.command == "smoke":
            import os
            env=dict(os.environ,SDL_VIDEODRIVER="dummy",SDL_AUDIODRIVER="dummy",SDL_RENDER_DRIVER="software")
            process=subprocess.Popen([str(RUNTIME/"OpenBOR.exe"),str(module)],cwd=RUNTIME,env=env)
            try:
                process.wait(timeout=8)
                raise RuntimeError("Native engine exited before completing the startup smoke window")
            except subprocess.TimeoutExpired:
                process.terminate(); process.wait(timeout=5)
            logs=list((RUNTIME/"Logs").glob("*.txt"))
            for log in logs:
                text=log.read_text(errors="replace")
                print(text[-6000:])
                if "An Error Occurred" in text or "Error loading" in text or "Unable to load" in text:
                    raise RuntimeError("Native engine reported a module loading error")
            print("PASS: native engine loaded shared models, sprites, fonts and menu without a fatal error; gameplay remains a manual comparison")

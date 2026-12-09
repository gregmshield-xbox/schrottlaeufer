"""Bereitet die Quaternius Universal Base Characters für Schrottläufer auf:
- schlanke GLB ohne Bilder (Materialien werden im Spiel gesetzt)
- Hautfarbe-Textur verkleinert
- Kleidungsmaske im UV-Raum: R=Jacke, G=Hose, B=Stiefel, A=Handschuhe (aus den Knochengewichten)
"""
import json, struct, os, sys, math
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

SRC = sys.argv[1]
OUT = sys.argv[2]
os.makedirs(OUT, exist_ok=True)
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def acc(j, buf, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    dt = CT[a["componentType"]]
    n = NC[a["type"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 0)
    item = np.dtype(dt).itemsize * n
    if stride and stride != item:
        raw = np.frombuffer(buf, np.uint8, count=stride * a["count"], offset=off).reshape(a["count"], stride)[:, :item]
        arr = np.frombuffer(raw.tobytes(), dt).reshape(a["count"], n)
    else:
        arr = np.frombuffer(buf, dt, count=a["count"] * n, offset=off).reshape(a["count"], n)
    if a.get("normalized"):
        arr = arr.astype(np.float32) / np.iinfo(dt).max
    return arr


def region(bone, y):
    b = bone.lower()
    if b in ("head", "neck_01"):
        return 0
    if b.startswith(("hand", "index", "middle", "pinky", "ring", "thumb")):
        return 4
    if b.startswith(("foot", "ball")):
        return 3
    if b.startswith("calf"):
        return 3 if y < 0.36 else 2
    if b.startswith(("thigh", "pelvis", "root")):
        return 2
    return 1  # Rumpf, Schlüsselbein, Arme -> Jacke


def build(name, gltf_file, tex_file, tag):
    j = json.load(open(os.path.join(SRC, gltf_file)))
    buf = open(os.path.join(SRC, j["buffers"][0]["uri"]), "rb").read()
    skin = j["skins"][0]
    jnames = [j["nodes"][k]["name"] for k in skin["joints"]]
    body = max(range(len(j["meshes"])), key=lambda m: j["accessors"][j["meshes"][m]["primitives"][0]["attributes"]["POSITION"]]["count"])
    prim = j["meshes"][body]["primitives"][0]
    P = acc(j, buf, prim["attributes"]["POSITION"])
    UV = acc(j, buf, prim["attributes"]["TEXCOORD_0"]).astype(np.float64)
    J = acc(j, buf, prim["attributes"]["JOINTS_0"])
    Wt = acc(j, buf, prim["attributes"]["WEIGHTS_0"])
    I = acc(j, buf, prim["indices"]).reshape(-1, 3)
    dom = J[np.arange(len(J)), np.argmax(Wt, axis=1)]
    reg = np.array([region(jnames[d], P[i, 1]) for i, d in enumerate(dom)])
    S = 1024
    layers = [Image.new("L", (S, S), 0) for _ in range(5)]
    draws = [ImageDraw.Draw(l) for l in layers]
    for tri in I:
        r = np.bincount(reg[tri], minlength=5).argmax()
        pts = [(UV[v, 0] * S, UV[v, 1] * S) for v in tri]
        draws[r].polygon(pts, fill=255)
    # Lücken an UV-Nähten schließen
    arrs = [np.array(l.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))) for l in layers]
    tot = np.maximum(sum(a.astype(np.float32) for a in arrs), 1)
    norm = [(a / tot * 255).astype(np.uint8) for a in arrs]
    mask = Image.merge("RGBA", [Image.fromarray(norm[1]), Image.fromarray(norm[2]), Image.fromarray(norm[3]), Image.fromarray(norm[4])])
    mask.save(os.path.join(OUT, f"mask_{tag}.png"))
    Image.open(os.path.join(SRC, tex_file)).convert("RGB").resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, f"skin_{tag}.png"))
    # GLB ohne Bilder; Materialnamen vereinheitlichen
    names = ["brows", "eyes", "body"]
    for i, m in enumerate(j["meshes"]):
        mat = m["primitives"][0].get("material")
        if mat is not None:
            j["materials"][mat] = {"name": "body" if i == body else ("eyes" if "eye" in m["name"].lower() or i == 1 else "brows"),
                                   "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0, "roughnessFactor": 1}}
    for k in ("images", "textures", "samplers"):
        j.pop(k, None)
    j["buffers"] = [{"byteLength": len(buf)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    bb = buf + b"\0" * ((4 - len(buf) % 4) % 4)
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bb))
    out += struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bb), 0x004E4942) + bb
    open(os.path.join(OUT, f"runner_{tag}.glb"), "wb").write(out)
    cnt = np.bincount(reg, minlength=5)
    print(name, "Ecken je Bereich (Haut, Jacke, Hose, Stiefel, Handschuhe):", cnt.tolist())


build("Mann", "Superhero_Male_FullBody.gltf", "T_Superhero_Male_Dark.png", "m")
build("Frau", "Superhero_Female_FullBody.gltf", "T_Superhero_Female_Dark_BaseColor.png", "f")
Image.open(os.path.join(SRC, "T_Eye_Brown.png")).convert("RGB").resize((128, 128)).save(os.path.join(OUT, "eye.png"))

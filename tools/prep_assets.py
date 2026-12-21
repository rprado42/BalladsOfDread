#!/usr/bin/env python3
"""Asset prep (run once; outputs are committed).
 1) Copies the used Quaternius Medieval Village MegaKit glTF models into res://assets/models/quaternius_medieval/,
    strips normal/ORM/roughness maps (PS1 look), sets nearest sampling, downsizes base-colour textures to 256 px.
 2) Generates seamless procedural textures (dirt, cobble, thatch, wood, crypt stone, ...) into res://assets/textures/.
Usage: prep_assets.py <megakit_gltf_dir> <out_assets_dir>
"""
import json, os, shutil, sys
import numpy as np
from PIL import Image

MODELS = """Wall_Plaster_Straight Wall_Plaster_Door_Round Wall_Plaster_Window_Wide_Round Wall_Plaster_Window_Wide_Flat
Wall_UnevenBrick_Straight Wall_UnevenBrick_Door_Round Wall_UnevenBrick_Window_Wide_Round Wall_UnevenBrick_Window_Thin_Round
Wall_Plaster_Door_Flat Wall_UnevenBrick_Door_Flat Wall_Arch Corner_Exterior_Wood Corner_Exterior_Brick
Door_1_Round Door_1_Flat Window_Wide_Round1 WindowShutters_Wide_Round_Closed
Roof_RoundTiles_6x6 Roof_RoundTiles_6x10 Roof_RoundTiles_6x8 Roof_RoundTiles_4x6 Roof_RoundTiles_8x8 Roof_RoundTiles_8x14 Roof_RoundTiles_8x10 Roof_Tower_RoundTiles
Roof_Front_Brick6 Roof_Front_Brick8 Roof_Wooden_2x1 Prop_Chimney
Floor_UnevenBrick Floor_WoodDark Floor_Brick
Prop_Crate Prop_Wagon Prop_WoodenFence_Single Prop_WoodenFence_Extension1 Prop_MetalFence_Simple Prop_MetalFence_Ornament
Prop_Support Prop_Brick1 Prop_Brick2 Prop_Brick3 Prop_Brick4 Stairs_Exterior_Straight Wall_BottomCover Prop_ExteriorBorder_Straight1""".split()

TEX_SIZE = 256

def prep_models(src, dst):
    os.makedirs(dst, exist_ok=True)
    used_tex = set()
    for n in MODELS:
        g = json.load(open(f"{src}/{n}.gltf"))
        keep = set()
        for m in g["materials"]:
            m.pop("normalTexture", None)
            m.pop("occlusionTexture", None)
            pbr = m.setdefault("pbrMetallicRoughness", {})
            pbr.pop("metallicRoughnessTexture", None)
            pbr["metallicFactor"] = 0.0
            pbr["roughnessFactor"] = 1.0
            if "baseColorTexture" in pbr:
                keep.add(pbr["baseColorTexture"]["index"])
        remap = {}
        tex, img = [], []
        for i, t in enumerate(g.get("textures", [])):
            if i in keep:
                remap[i] = len(tex)
                img_i = t["source"]
                img.append(g["images"][img_i])
                t = dict(t, source=len(img) - 1)
                tex.append(t)
        for m in g["materials"]:
            b = m["pbrMetallicRoughness"].get("baseColorTexture")
            if b:
                b["index"] = remap[b["index"]]
        g["textures"], g["images"] = tex, img
        if not tex:
            g.pop("textures"); g.pop("images")
        g["samplers"] = [{"magFilter": 9728, "minFilter": 9984}]
        for t in g.get("textures", []):
            t["sampler"] = 0
        for im in g.get("images", []):
            used_tex.add(im["uri"])
        shutil.copy(f"{src}/{g['buffers'][0]['uri']}", f"{dst}/{g['buffers'][0]['uri']}")
        json.dump(g, open(f"{dst}/{n}.gltf", "w"), separators=(",", ":"))
    for t in sorted(used_tex):
        im = Image.open(f"{src}/{t}").convert("RGB").resize((TEX_SIZE, TEX_SIZE), Image.LANCZOS)
        im.save(f"{dst}/{t}", optimize=True)
    print("models", len(MODELS), "textures", sorted(used_tex))

# ---------------- procedural textures ----------------
rng = np.random.default_rng(7)

def tile_noise(n, octaves=4, base=4):
    """Seamless value noise via wrapped bilinear-ish upsampling of random grids."""
    out = np.zeros((n, n))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        g = base * 2 ** o
        grid = rng.random((g, g))
        # bicubic-ish wrap upsample using FFT zero-padding
        f = np.fft.fftshift(np.fft.fft2(grid))
        pad = np.zeros((n, n), complex)
        s = (n - g) // 2
        pad[s:s + g, s:s + g] = f
        up = np.real(np.fft.ifft2(np.fft.ifftshift(pad)))
        up = (up - up.min()) / (np.ptp(up) + 1e-9)
        out += up * amp
        tot += amp
        amp *= 0.5
    return out / tot

def lerp_palette(v, stops):
    v = np.clip(v, 0, 1)
    xs = [s[0] for s in stops]
    cols = np.array([s[1] for s in stops], float)
    out = np.stack([np.interp(v, xs, cols[:, c]) for c in range(3)], -1)
    return out

def save(arr, name, out, levels=24):
    arr = np.clip(arr, 0, 255)
    arr = np.round(arr / 255 * levels) / levels * 255  # posterize: PS1 palette feel
    Image.fromarray(arr.astype(np.uint8)).save(f"{out}/{name}.png", optimize=True)

def voronoi(n, cells, jitter=0.8):
    pts = []
    for i in range(cells):
        for j in range(cells):
            pts.append(((i + 0.5 + (rng.random() - .5) * jitter) / cells * n, (j + 0.5 + (rng.random() - .5) * jitter) / cells * n))
    pts = np.array(pts)
    yy, xx = np.mgrid[0:n, 0:n]
    d1 = np.full((n, n), 1e9); d2 = np.full((n, n), 1e9); idx = np.zeros((n, n), int)
    for k, (px, py) in enumerate(pts):
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                d = np.hypot(xx - (px + ox), yy - (py + oy))
                m = d < d1
                d2 = np.where(m, d1, np.minimum(d2, d))
                idx = np.where(m, k, idx)
                d1 = np.where(m, d, d1)
    return d1, d2, idx

def gen_textures(out):
    os.makedirs(out, exist_ok=True)
    n = TEX_SIZE
    big = tile_noise(n, 5, 4); fine = tile_noise(n, 3, 32)
    # dirt (with sparse grass tufts)
    v = big * .6 + fine * .4
    dirt = lerp_palette(v, [(0, (38, 30, 22)), (.5, (70, 56, 40)), (1, (98, 80, 58))])
    grass = tile_noise(n, 4, 8)
    mask = np.clip((grass - .55) * 6, 0, 1)[..., None]
    dirt = dirt * (1 - mask * .8) + np.array([40, 52, 28]) * mask * .8 * (0.6 + fine[..., None] * .8)
    save(dirt, "dirt", out)
    # cobble
    d1, d2, idx = voronoi(n, 7)
    edge = np.clip((d2 - d1) / 5.0, 0, 1)
    tone = (idx * 37 % 17) / 17.0
    stone = lerp_palette(tone * .5 + fine * .4 + .1, [(0, (60, 58, 56)), (.6, (100, 97, 92)), (1, (128, 124, 116))])
    cob = stone * (0.25 + 0.75 * edge[..., None]) + 0
    save(cob, "cobble", out)
    # thatch: streaky straw
    sx = np.tile(rng.random((1, n // 2)), (n, 1))
    sx = np.kron(sx, np.ones((1, 2)))
    streak = sx * .5 + tile_noise(n, 3, 16) * .5
    shift = (np.sin(np.arange(n) / n * 2 * np.pi * 6)[:, None] * 0.12)
    streak = streak * (0.7 + 0.3 * (np.sin(np.arange(n)[:, None] / n * 2 * np.pi * 10) * .5 + .5))
    save(lerp_palette(streak, [(0, (52, 40, 22)), (.5, (112, 92, 52)), (1, (158, 134, 80))]), "thatch", out)
    # wood planks
    planks = 4
    row = (np.arange(n) * planks // n)[:, None] * np.ones((1, n))
    grain = tile_noise(n, 4, 2)
    gx = np.sin((np.arange(n)[None, :] / n * 2 * np.pi * 14) + grain * 8) * .5 + .5
    pid = (row * 53 % 7) / 7
    seam = ((np.arange(n)[:, None] % (n // planks)) < 2).astype(float) * np.ones((1, n))
    wood = lerp_palette(gx * .35 + pid * .3 + fine * .15 + .1, [(0, (36, 24, 14)), (.5, (84, 58, 34)), (1, (118, 86, 54))])
    wood = wood * (1 - .6 * seam[..., None])
    save(wood, "wood", out)
    # crypt stone: big blocks, damp and dark
    rows = 4
    yy, xx = np.mgrid[0:n, 0:n]
    r = yy * rows // n
    off = (r % 2) * (n // 8)
    cx = ((xx + off) % (n // 4))
    mortar = ((yy % (n // rows)) < 3) | (cx < 3)
    blk = ((r * 4 + ((xx + off) // (n // 4))) * 29 % 11) / 11
    cs = lerp_palette(blk * .4 + fine * .35 + big * .25, [(0, (24, 26, 28)), (.6, (52, 55, 58)), (1, (78, 80, 80))])
    cs[mortar] *= .45
    save(cs, "crypt_stone", out)
    # blood: dark red splatter on transparent-ish (opaque tile used by stains)
    b = tile_noise(n, 4, 4)
    bl = lerp_palette(b, [(0, (40, 4, 4)), (1, (96, 12, 10))])
    save(bl, "blood", out)
    # moss/stone path (road): cobble darker for the village road
    road = cob * .8
    save(road, "road", out)
    print("procedural textures ->", out)

if __name__ == "__main__":
    src, out = sys.argv[1], sys.argv[2]
    prep_models(src, f"{out}/models/quaternius_medieval")
    gen_textures(f"{out}/textures")

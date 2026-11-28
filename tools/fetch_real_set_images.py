"""Fetches authentic finished LEGO set photos from Rebrickable's public BunnyCDN
(https://cdn.rebrickable.com/media/sets/<set_num>-1.jpg) for all 220 real-world LEGO sets
in data/sets/*.json and composites them into crisp 320x240 collector box-art PNGs!
Studio Originals (4 sets) keep their custom 3D studio renders."""
import concurrent.futures
import glob
import io
import json
import os
import re
import subprocess
from PIL import Image, ImageDraw, ImageFont

PROJ = r"d:\Stuffs\Code Projects\PROJECTS\Dev Game Studio\Lego For Life"
SETS_DIR = os.path.join(PROJ, "data", "sets")
OUT_DIR = os.path.join(PROJ, "assets", "previews")
RAW_CACHE = r"C:\Users\Admin\.gemini\antigravity\brain\0409118b-1e2b-4df0-b2d6-7422f06a4e6b\scratch\rebrickable_raw"
FONT_BOLD = os.path.join(PROJ, "assets", "fonts", "InstrumentSans-Bold.ttf")
FONT_REG = os.path.join(PROJ, "assets", "fonts", "InstrumentSans-Regular.ttf")
FONT_MONO = os.path.join(PROJ, "assets", "fonts", "JetBrainsMono-Bold.ttf")

os.makedirs(RAW_CACHE, exist_ok=True)
os.makedirs(OUT_DIR, exist_ok=True)

RARITY_COLORS = {
    "COMMON":    (170, 163, 152),
    "UNCOMMON":  (76, 195, 138),
    "RARE":      (90, 169, 230),
    "EPIC":      (180, 122, 234),
    "LEGENDARY": (229, 154, 36),
    "MASTER":    (229, 110, 184),
}


def compute_rarity(brick_count: int, step_count: int) -> str:
    c = brick_count + step_count * 2
    if c <= 38:
        return "COMMON"
    if c <= 46:
        return "UNCOMMON"
    if c <= 54:
        return "RARE"
    if c <= 61:
        return "EPIC"
    if c <= 84:
        return "LEGENDARY"
    return "MASTER"


def fetch_rebrickable_image(set_num: str) -> bytes | None:
    cache_p = os.path.join(RAW_CACHE, f"{set_num}.img")
    if os.path.exists(cache_p) and os.path.getsize(cache_p) > 2000:
        with open(cache_p, "rb") as f:
            return f.read()

    # Try standard Rebrickable CDN URLs (-1.jpg, -1.png, -2.jpg) with retry via curl.exe
    urls = [
        f"https://cdn.rebrickable.com/media/sets/{set_num}-1.jpg",
        f"https://cdn.rebrickable.com/media/sets/{set_num}-1.png",
        f"https://cdn.rebrickable.com/media/sets/{set_num}-1.webp",
        f"https://cdn.rebrickable.com/media/sets/{set_num}-2.jpg",
    ]
    for _attempt in range(2):
        for url in urls:
            res = subprocess.run(
                ["curl.exe", "-sSLf", "--max-time", "20", "-A", "LegoForLifeAssetBuilder/1.0", url],
                capture_output=True,
            )
            if res.returncode == 0 and len(res.stdout) > 2000:
                try:
                    im = Image.open(io.BytesIO(res.stdout))
                    im.verify()
                    with open(cache_p, "wb") as f:
                        f.write(res.stdout)
                    return res.stdout
                except Exception:
                    continue
    return None


def composite_box_card(raw_bytes: bytes, sdata: dict) -> Image.Image:
    W, H = 320, 240
    src = Image.open(io.BytesIO(raw_bytes)).convert("RGBA")

    # Trim uniform pure-white margins slightly so the finished LEGO set fills the box hero area generously!
    bg_check = Image.new("RGB", src.size, (255, 255, 255))
    rgb = Image.alpha_composite(bg_check.convert("RGBA"), src).convert("RGB")
    # Compute bounding box of non-near-white pixels
    px = rgb.load()
    sw, sh = rgb.size
    min_x, min_y, max_x, max_y = sw, sh, 0, 0
    step = max(1, min(sw, sh) // 200)
    for y in range(0, sh, step):
        for x in range(0, sw, step):
            r, g, b = px[x, y]
            if r < 245 or g < 245 or b < 245:
                if x < min_x: min_x = x
                if y < min_y: min_y = y
                if x > max_x: max_x = x
                if y > max_y: max_y = y
    if max_x > min_x + 20 and max_y > min_y + 20:
        pad_x = max(8, int((max_x - min_x) * 0.04))
        pad_y = max(8, int((max_y - min_y) * 0.04))
        crop_box = (
            max(0, min_x - pad_x),
            max(0, min_y - pad_y),
            min(sw, max_x + pad_x),
            min(sh, max_y + pad_y),
        )
        rgb = rgb.crop(crop_box)

    # Seamless pure-white studio backdrop so official LEGO product photos blend invisibly edge-to-edge!
    canvas = Image.new("RGBA", (W, H), (255, 255, 255, 255))

    # Fit real finished model photo prominently in upper/center area above the title bar
    avail_w = W - 12
    avail_h = H - 56
    rw, rh = rgb.size
    scale = min(avail_w / rw, avail_h / rh)
    nw = max(1, int(round(rw * scale)))
    nh = max(1, int(round(rh * scale)))
    resized = rgb.resize((nw, nh), Image.Resampling.LANCZOS)
    ox = (W - nw) // 2
    oy = 12 + (avail_h - nh) // 2
    canvas.paste(resized, (ox, oy))

    # Crisp high-contrast dark studio bottom bar (holds set code + title cleanly)
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for y in range(H - 60, H):
        t = (y - (H - 60)) / 60.0
        alpha = int(min(242, (t ** 0.72) * 248))
        od.line([(0, y), (W, y)], fill=(15, 15, 19, alpha))

    # Top-left iconic red LFL square badge
    od.rounded_rectangle([8, 8, 34, 30], radius=5, fill=(214, 30, 38, 245), outline=(255, 255, 255, 220), width=1)
    f_lfl = ImageFont.truetype(FONT_BOLD, 11)
    od.text((12, 12), "LFL", font=f_lfl, fill=(255, 255, 255, 255))

    # Top-right sleek dark pill with exact piece count & rarity tier dot
    bcount = len(sdata.get("bricks", []))
    rarity = compute_rarity(bcount, int(sdata.get("steps", 1)))
    rcol = RARITY_COLORS.get(rarity, (180, 180, 180))
    pill_txt = f"{bcount} PCS · {rarity}"
    f_pill = ImageFont.truetype(FONT_MONO, 9)
    tb = od.textbbox((0, 0), pill_txt, font=f_pill)
    pw = (tb[2] - tb[0]) + 22
    px0 = W - pw - 8
    od.rounded_rectangle([px0, 8, W - 8, 26], radius=9, fill=(16, 16, 20, 215), outline=(*rcol, 200), width=1)
    od.ellipse([px0 + 6, 14, px0 + 12, 20], fill=(*rcol, 255))
    od.text((px0 + 16, 11), pill_txt, font=f_pill, fill=(245, 242, 234, 255))

    # Bottom subtitle & crisp title
    sub = str(sdata.get("subtitle", "")).upper()
    name = str(sdata.get("name", sdata["id"]))
    f_sub = ImageFont.truetype(FONT_MONO, 9)
    f_title = ImageFont.truetype(FONT_BOLD, 13)
    if len(name) > 32:
        name = name[:31] + "…"
    od.text((10, H - 36), sub, font=f_sub, fill=(*rcol, 240))
    od.text((10, H - 22), name, font=f_title, fill=(255, 255, 255, 255))

    # Crisp thin border matching rarity accent
    od.rounded_rectangle([0, 0, W - 1, H - 1], radius=4, outline=(*rcol, 150), width=2)

    out = Image.alpha_composite(canvas, overlay).convert("RGB")
    return out


def process_one(path: str) -> tuple[str, str, str]:
    with open(path, encoding="utf-8") as f:
        sdata = json.load(f)
    sid = sdata["id"]
    sub = sdata.get("subtitle", "")
    m = re.search(r"#(\d{4,6})", sub)
    if not m:
        return (sid, "SKIP_ORIGINAL", sub)
    set_num = m.group(1)
    raw = fetch_rebrickable_image(set_num)
    if raw is None:
        return (sid, "MISS", f"{set_num} | {sdata['name']}")
    card = composite_box_card(raw, sdata)
    out_path = os.path.join(OUT_DIR, f"{sid}.png")
    card.save(out_path, format="PNG", optimize=True)
    return (sid, "OK", set_num)


def main():
    paths = sorted(glob.glob(os.path.join(SETS_DIR, "*.json")))
    ok, misses, orig = [], [], []
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        for sid, status, info in ex.map(process_one, paths):
            if status == "OK":
                ok.append(sid)
            elif status == "SKIP_ORIGINAL":
                orig.append(sid)
            else:
                misses.append((sid, info))
    print(f"=== REAL LEGO FINISHED-SET PHOTOS DONE: OK={len(ok)}, ORIGINALS={len(orig)}, MISSES={len(misses)} ===")
    for m in misses:
        print("  MISS:", m)


if __name__ == "__main__":
    main()

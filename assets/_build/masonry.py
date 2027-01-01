"""Duvarın sıvası dökülen yerlerinden çıkan taşlar. Kullanım: python masonry.py [model adı ...]   (adsız: hepsi)

KayKit'in her panele yapıştırdığı on bir kutu taş atılır; yerlerine duvar örgüsünün gözlerine oturan yuvarlak köşeli taşlar
gelir. Örgünün ölçüsü oyundaki gölgelendiriciyle birdir (visuals/materials/room_wall.gdshaderinc, BRICK): bir panelde yan yana
yedi, üst üste on iki taş; örgü panelden panele sürer. Her taş ikinci doku koordinatında hangi gözde durduğunu söyler:
  (0, 0)          duvarın kendisi
  (x, y)          gözün ortası, m; gölgelendirici taşı aynı sıranın sıvası dökülmüş bir gözüne taşır, yoksa duvara gömer
  (x, y + FIXED)  yanı kapı, pencere ya da direk olduğu için yerinden oynamayan taş
Taşlar köşe listesinin sonundadır ve sayıları `extras.masonry`dedir: `glb_tools.load` onları uzak basamaklar gibi söker, o
yüzden duvarı yeniden giydirince (`build_models.py`) bu betik de yeniden çalıştırılır.
"""
import random
import sys
from pathlib import Path

import numpy as np

import far
import glb_tools as glb

FOLDER = Path(__file__).resolve().parent.parent / "structure"
WALLS = ("wall", "wall_arched", "wall_archedwindow_gated", "wall_archedwindow_open", "wall_cracked", "wall_crawl", "wall_doorway", "wall_gap",
         "wall_gated", "wall_open_scaffold", "wall_scaffold", "wall_window_open", "wall_window_open_scaffold")
WIDE, TALL = 4 / 7, 1 / 3        # m, bir göz
ROWS = range(2, 9)               # alt kuşak 0,52 m'de biter, üst kuşak 3,20 m'de başlar
GROUPS = (((0, 1, 2), (3, 4, 5, 6)), ((1, 2, 3), (4, 5, 6)))  # çift ve tek sırada bir taşın dolaştığı gözler
SKIPPED = {1: {(3, 1), (6, 0)}, -1: {(4, 0), (7, 1)}}         # düz yüzde taşsız bırakılan gruplar
FIXED = 8.0
FACES = (0.25, 0.05)             # m, duvarın düz yüzü ve kemerli nişin dibi; ortadan
OLD = (0.305, 0.091)             # m, KayKit taşının boyu ve kalınlığı; eni yerine göre kısalır
LIGHT, DEEP = 0.065, 0.175       # atlasın taş sütununda üst kenarın açığı, alt kenarın koyusu
COLUMN = (0.150, 0.200)


def centre(row: int, cell: int) -> tuple[float, float]:
    return -2 + (cell + 0.5 * (1 - row % 2)) * WIDE, (row + 0.5) * TALL


def strip(doc: dict, blob: bytes, mesh: dict) -> tuple[dict, np.ndarray]:
    """Gövdenin köşeleri ve üçgenleri, KayKit'in kabartma taşları olmadan. Pencere ve demir taşları (`dress`) kalır."""
    prim = mesh["primitives"][0]
    data = {kind: glb.view(doc, blob, i) for kind, i in prim["attributes"].items()}
    index = glb.view(doc, blob, prim["indices"]).ravel().astype(int)
    own = mesh.get("extras", {}).get("own", [len(data["POSITION"])])[0]
    gone = np.zeros(len(data["POSITION"]), bool)
    for island in glb.components(data["POSITION"], index):
        size = np.ptp(data["POSITION"][island], axis=0)
        low = np.abs(data["POSITION"][island][:, 2]).min()
        if island.max() < own and size[0] < 0.7 and np.abs(size[1:] - OLD).max() < 0.02 and min(abs(low + 0.011 - face) for face in FACES) < 0.004:
            gone[island] = True
    index = index.reshape(-1, 3)
    index = index[~gone[index].any(axis=1)]
    place = np.cumsum(~gone) - 1
    if "extras" in mesh:
        mesh["extras"]["own"] = [int((~gone[:own]).sum()), int(3 * (index < own).all(axis=1).sum())]
    return {kind: v[~gone] for kind, v in data.items()}, place[index].ravel()


def depths(soup: np.ndarray, at: np.ndarray) -> np.ndarray:
    """`at` noktalarına karşıdan bakınca görülen yüzün derinliği; delikte -9."""
    a, b, c = soup[:, None, 0], soup[:, None, 1], soup[:, None, 2]
    cross = lambda p, q, r: (q[..., 0] - p[..., 0]) * (r[..., 1] - p[..., 1]) - (q[..., 1] - p[..., 1]) * (r[..., 0] - p[..., 0])
    area = cross(a, b, c)
    with np.errstate(divide="ignore", invalid="ignore"):
        u, v = cross(b, c, at[None]) / area, cross(c, a, at[None]) / area
        inside = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (np.abs(area) > 1e-9)
        z = u * a[..., 2] + v * b[..., 2] + (1 - u - v) * c[..., 2]
    return np.where(inside, z, -9).max(axis=0)


def free(soup: np.ndarray) -> dict[tuple[int, int], float]:
    """Önünde de üstünde de bir şey olmayan gözler ve yüzlerinin derinliği."""
    out = {}
    for row in ROWS:
        for cell in range(row % 2, 7):
            x, y = centre(row, cell)
            at = np.array([(x + i * WIDE * 0.49, y + j * TALL * 0.49) for i in np.linspace(-1, 1, 9) for j in np.linspace(-1, 1, 7)])
            seen = depths(soup, at)
            face = next((f for f in FACES if (np.abs(seen - f) < 0.004).all()), None)
            if face:
                out[row, cell] = face
    return out


def stone(x: float, y: float, face: float, rng: random.Random) -> tuple[list, list, list, list]:
    """Sekiz köşeli, kenarı pahlı taş; ön yüzü hafif bombeli. Yerler, yönler, dokular, üçgenler."""
    half, tall = WIDE / 2 - rng.uniform(0.014, 0.026), TALL / 2 - rng.uniform(0.012, 0.022)
    points = []
    for sx, sy, first in ((1, -1, False), (1, 1, True), (-1, 1, False), (-1, -1, True)):  # saat yönünün tersine
        cut, drop = rng.uniform(0.045, 0.085), rng.uniform(0.035, 0.065)
        pair = [(sx * half, sy * (tall - drop)), (sx * (half - cut), sy * tall)]
        points += pair if first else pair[::-1]
    out = rng.uniform(0.046, 0.060)
    place, turn, art, index = [], [], [], []
    for inset, z, bow in ((0.0, face - 0.012, 1.3), (rng.uniform(0.024, 0.032), face + out, 0.42)):
        for px, py in points:
            away = np.array([px / half, py / tall])
            away = away / np.linalg.norm(away)
            px, py = px - np.sign(px) * inset, py - np.sign(py) * inset
            place.append((x + px, y + py, z))
            n = np.array([away[0] * bow, away[1] * bow, 1.0])
            turn.append(n / np.linalg.norm(n))
    place.append((x + rng.uniform(-0.04, 0.04), y + rng.uniform(-0.02, 0.02), face + out + 0.004))
    turn.append(np.array([0.0, 0.0, 1.0]))
    for px, py, _ in place:
        down = 0.5 - (py - y) / TALL
        art.append((COLUMN[0] + (COLUMN[1] - COLUMN[0]) * ((px - x) / WIDE + 0.5), LIGHT + (DEEP - LIGHT) * down))
    for i in range(8):
        j = (i + 1) % 8
        index += [i, j, 8 + j, i, 8 + j, 8 + i, 8 + i, 8 + j, 16]
    return place, turn, art, index


def lay(name: str) -> str:
    path = FOLDER / f"{name}.glb"
    doc, blob = glb.load(path)
    node = next(n for n in doc["nodes"] if n["name"] == name)
    mesh = doc["meshes"][node["mesh"]]
    data, index = strip(doc, blob, mesh)
    own = [len(data["POSITION"]), len(index)]
    others = [glb.view(doc, blob, p["attributes"]["POSITION"])[glb.view(doc, blob, p["indices"]).ravel()].reshape(-1, 3, 3) for p in mesh["primitives"][1:]]
    soup = np.concatenate([data["POSITION"][index].reshape(-1, 3, 3), *others])
    new = {kind: [] for kind in ("POSITION", "NORMAL", "TEXCOORD_0", "TEXCOORD_1")}
    faces, moving = [], 0
    for side in (1, -1):
        mirrored = soup * (side, 1, side)   # arka yüz, duvarın çevresinde yarım tur dönmüş ön yüzdür
        open_cells = free(mirrored)
        for row in ROWS:
            for number, group in enumerate(GROUPS[row % 2]):
                if side < 0:   # gölgelendirici grupları duvarın kendi ekseninde sayar
                    group = tuple(6 + row % 2 - cell for cell in group)
                rng = random.Random(f"{name} {side} {row} {number}")
                ready = [cell for cell in group if open_cells.get((row, cell)) == FACES[0]]
                whole = len(ready) == len(group)
                if whole:
                    cells = [] if (row, number) in SKIPPED[side] else [rng.choice(ready)]
                else:
                    ready = [cell for cell in group if (row, cell) in open_cells]
                    cells = rng.sample(ready, (len(ready) + 1) // 2)
                for cell in cells:
                    x, y = centre(row, cell)
                    place, turn, art, tris = stone(x, y, open_cells[row, cell], rng)
                    first = own[0] + len(new["POSITION"])
                    new["POSITION"] += [(px * side, py, pz * side) for px, py, pz in place]
                    new["NORMAL"] += [(nx * side, ny, nz * side) for nx, ny, nz in turn]
                    new["TEXCOORD_0"] += art
                    new["TEXCOORD_1"] += [(x * side, y + (0 if whole else FIXED))] * len(place)
                    faces += [first + i for i in tris]
                    moving += whole
    count = len(new["POSITION"]) // 17
    data["TEXCOORD_1"] = np.zeros((own[0], 2), "<f4")
    data = {kind: np.concatenate([v, np.array(new[kind], "<f4").reshape(-1, v.shape[1])]) for kind, v in data.items()}
    mesh["extras"] = {**mesh.get("extras", {}), "masonry": own}
    glb.save(path, doc, glb.refill(doc, blob, mesh["primitives"][0], data, np.concatenate([index, np.array(faces, int)])))
    return f"{name}: {count} taş ({moving} gezen), {(len(index) + len(faces)) // 3} üçgen"


if __name__ == "__main__":
    names = sys.argv[1:] or WALLS
    for name in names:
        print(lay(name))
    far.add([FOLDER / f"{name}.glb" for name in names])

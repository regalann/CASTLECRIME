"""GLB okuma, ölçekleme ve yazma. Yalnızca Python standart kitaplığı ve numpy ister."""
import base64
import json
import struct
from pathlib import Path

import numpy as np


def load(path: Path, stones: bool = False) -> tuple[dict, bytes]:
    """Model, sonradan eklenen uzak basamakları ve (`stones` istenmedikçe) duvar taşları sökülmüş olarak."""
    raw = path.read_bytes()
    if raw[:4] == b"glTF":
        size = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + size])
        rest = raw[20 + size:]
        blob = _without_far(doc, rest[8:8 + struct.unpack_from("<I", rest)[0]] if rest else b"")
        if not stones:
            _without_stones(doc, blob)
        return doc, blob
    doc = json.loads(raw)
    uri = doc["buffers"][0]["uri"]
    if uri.startswith("data:"):
        return doc, base64.b64decode(uri.split(",", 1)[1])
    if "/" in uri or "\\" in uri:
        raise ValueError(f"beklenmeyen tampon yolu: {uri}")
    return doc, (path.parent / uri).read_bytes()


def _without_far(doc: dict, blob: bytes) -> bytes:
    """Uzak basamaklar (far.py) en sona eklenir ve eldeki köşelere bağlıdır; modeli değiştirecek olan onlarsız görür."""
    primitives = [p for mesh in doc.get("meshes", []) for p in mesh["primitives"] if "far" in p.get("extras", {})]
    if not primitives:
        return blob
    first = min(p["extras"].pop("far")["view"] for p in primitives)
    end = doc["bufferViews"][first]["byteOffset"]
    del doc["bufferViews"][first:]
    doc["buffers"][0]["byteLength"] = end
    for p in primitives:
        if not p["extras"]:
            del p["extras"]
    return blob[:end]


def _without_stones(doc: dict, blob: bytes) -> None:
    """Duvarın öne çıkan taşları (masonry.py) da köşe listesinin sonundadır; duvarı değiştirecek olan onlarsız görür."""
    for mesh in doc.get("meshes", []):
        if "masonry" not in mesh.get("extras", {}):
            continue
        points, corners = mesh["extras"].pop("masonry")
        if not mesh["extras"]:
            del mesh["extras"]
        prim = mesh["primitives"][0]
        del prim["attributes"]["TEXCOORD_1"]
        doc["accessors"][prim["indices"]]["count"] = corners
        for kind, i in prim["attributes"].items():
            doc["accessors"][i]["count"] = points
            if kind == "POSITION":
                data = view(doc, blob, i)
                doc["accessors"][i] |= {"min": data.min(axis=0).tolist(), "max": data.max(axis=0).tolist()}


def share_textures(doc: dict) -> None:
    """Gömülü dokuları atar, bütün modellerin ortak kullandığı dosyalara bağlar."""
    for image in doc.get("images", []):
        image.pop("bufferView", None)
        image.pop("mimeType", None)
        image["uri"] = f"../textures/{image['name']}.png"
    for material in doc.get("materials", []):
        if material["name"] == "treasure":  # cilası ve ışığı da dokudandır (treasure_art.py)
            surface = material["pbrMetallicRoughness"]
            surface |= {"metallicFactor": 1, "roughnessFactor": 1, "metallicRoughnessTexture": {"index": _texture(doc, "treasure_finish")}}
            material |= {"emissiveFactor": [1, 1, 1], "emissiveTexture": {"index": _texture(doc, "treasure_glow")}}


def _texture(doc: dict, name: str) -> int:
    doc["images"].append({"name": name, "uri": f"../textures/{name}.png"})
    doc["textures"].append({**doc["textures"][0], "source": len(doc["images"]) - 1})
    return len(doc["textures"]) - 1


def drop_tangents(doc: dict) -> None:
    """Teğet hiçbir malzemede kullanılmıyor; dosyada kalırsa Godot modeli sıkıştırmaz."""
    found = [prim["attributes"].pop("TANGENT", None) for mesh in doc["meshes"] for prim in mesh["primitives"]]
    if any(i is not None for i in found):
        _drop_unused(doc)


def _bring(doc: dict, blob: bytes, new: dict) -> bytes:
    """`new` dosyasının verisini, dokusunu ve malzemesini `doc`a katar, içindeki numaraları kaydırır; verisi dönen blobun sonuna eklenir."""
    blob = bytes(blob) + b"\0" * (-len(blob) % 4)
    first = {key: len(doc.get(key, [])) for key in ("bufferViews", "accessors", "images", "samplers", "textures", "materials")}
    for view in new["bufferViews"]:
        view["byteOffset"] = view.get("byteOffset", 0) + len(blob)
    for acc in new["accessors"]:
        acc["bufferView"] += first["bufferViews"]
    for texture in new.get("textures", []):
        texture |= {key: texture[key] + first[many] for key, many in (("source", "images"), ("sampler", "samplers")) if key in texture}
    for material in new.get("materials", []):
        for info in [material.get("emissiveTexture"), *material["pbrMetallicRoughness"].values()]:
            if isinstance(info, dict):
                info["index"] += first["textures"]
    for mesh in new["meshes"]:
        for prim in mesh["primitives"]:
            prim["attributes"] = {kind: i + first["accessors"] for kind, i in prim["attributes"].items()}
            prim["indices"] += first["accessors"]
            prim["material"] += first["materials"]
    for key in first:
        if new.get(key):
            doc.setdefault(key, []).extend(new[key])
    return blob


def graft(doc: dict, blob: bytes, part: str, new: dict, extra: bytes) -> bytes:
    """`part` adlı düğümün mesh'ini `new` dosyasındaki aynı adlı düğümünkiyle değiştirir; düğüm ve çarpışması kalır."""
    mesh = new["meshes"][next(n["mesh"] for n in new["nodes"] if n["name"] == part)]
    blob = _bring(doc, blob, new)
    doc["meshes"][next(n["mesh"] for n in doc["nodes"] if n["name"] == part)] = mesh
    _drop_unused(doc)
    return blob + extra


def dress(doc: dict, blob: bytes, part: str, new: dict, extra: bytes, clear: list, bars: bool = False) -> bytes:
    """`new` dosyasının taşlarını `part` mesh'inin içine katar: aynı malzemeyle, tek seferde çizilir. Demir gibi kendi boyası
    olanlar ayrı yüzey olur. `clear`deki (x0, x1, y0, y1) kutularına değen kabartma taşlar, `bars` ise duvarın kara demirleri
    ve eşiğindeki kırıklar önce çıkarılır. Yeniden çalıştırınca eklenenler yenilenir."""
    mesh = doc["meshes"][next(n["mesh"] for n in doc["nodes"] if n["name"] == part)]
    prim = mesh["primitives"][0]
    base = {kind: view(doc, blob, i) for kind, i in prim["attributes"].items()}
    index = view(doc, blob, prim["indices"]).ravel().astype(int)
    if "extras" in mesh:  # daha önce giydirilmiş: duvarın kendi köşeleri baştadır
        base = {kind: v[:mesh["extras"]["own"][0]] for kind, v in base.items()}
        index = index[:mesh["extras"]["own"][1]]
    gone = np.zeros(len(base["POSITION"]), bool)
    for island in components(base["POSITION"], index):
        x, y, z = np.abs(base["POSITION"][island]).T
        if z.min() > 0.1 and z.max() < 0.46 and x.max() - x.min() < 0.8 and y.max() - y.min() < 0.5 and any(x.max() > a and x.min() < b and y.max() > c and y.min() < d for a, b, c, d in clear):
            gone[island] = True
        elif bars and (z.max() < 0.25 and y.min() > 0.6 or (np.floor(base["TEXCOORD_0"][island] * (8, 4)) == (3, 0)).all(axis=1).any()):
            gone[island] = True
    index = index.reshape(-1, 3)
    index = index[~gone[index].any(axis=1)]
    place = np.cumsum(~gone) - 1
    base, index = {kind: v[~gone] for kind, v in base.items()}, place[index].ravel()
    mesh["extras"] = {"own": [int((~gone).sum()), len(index)]}
    added = new["meshes"][0]["primitives"]
    stone = [add for add in added if new["materials"][add["material"]]["name"] == "kaykit"]
    for add in stone:
        count = len(base["POSITION"])
        base = {kind: np.concatenate([v, view(new, extra, add["attributes"][kind])]) for kind, v in base.items()}
        index = np.concatenate([index, view(new, extra, add["indices"]).ravel() + count])
    blob = _bring(doc, blob, new) + extra
    mesh["primitives"] = [prim] + [add for add in added if add not in stone]
    return refill(doc, blob, prim, base, index)


def refill(doc: dict, blob: bytes, prim: dict, data: dict[str, np.ndarray], index: np.ndarray) -> bytes:
    """Yüzeyin köşelerini ve üçgenlerini yenisiyle değiştirir; eskiler listeden düşer. Yeni blobu döndürür."""
    blob = bytearray(blob) + b"\0" * (-len(blob) % 4)
    for kind, data in [*data.items(), (None, index.reshape(-1, 1).astype("<u2" if len(data["POSITION"]) < 65536 else "<u4"))]:
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes, "target": 34962 if kind else 34963})
        acc = {"bufferView": len(doc["bufferViews"]) - 1, "count": len(data), "type": {1: "SCALAR", 2: "VEC2", 3: "VEC3"}[data.shape[1]],
               "componentType": {"f": 5126, "u": {2: 5123, 4: 5125}[data.itemsize] if data.dtype.kind == "u" else 0}[data.dtype.kind]}
        if kind == "POSITION":
            acc |= {"min": data.min(axis=0).tolist(), "max": data.max(axis=0).tolist()}
        doc["accessors"].append(acc)
        if kind:
            prim["attributes"][kind] = len(doc["accessors"]) - 1
        else:
            prim["indices"] = len(doc["accessors"]) - 1
        blob += data.tobytes() + b"\0" * (-data.nbytes % 4)
    _drop_unused(doc)
    return bytes(blob)


def _drop_unused(doc: dict) -> None:
    """Hiçbir mesh'in kullanmadığı veriyi listeden çıkarır; `save` onu dosyaya yazmaz."""
    if doc.get("skins") or doc.get("animations"):
        raise ValueError("iskeletli modelde veri silinmiyor")
    prims = [prim for mesh in doc["meshes"] for prim in mesh["primitives"]]
    used = sorted({i for prim in prims for i in [*prim["attributes"].values(), prim["indices"]]})
    place = {old: new for new, old in enumerate(used)}
    doc["accessors"] = [doc["accessors"][i] for i in used]
    for prim in prims:
        prim["attributes"] = {kind: place[i] for kind, i in prim["attributes"].items()}
        prim["indices"] = place[prim["indices"]]
    infos = lambda: [info for m in doc["materials"] for info in (m.get("emissiveTexture"), *m.get("pbrMetallicRoughness", {}).values()) if isinstance(info, dict)]
    _keep(doc, "materials", prims, "material")
    _keep(doc, "textures", infos(), "index")
    _keep(doc, "images", doc["textures"], "source")
    _keep(doc, "samplers", doc["textures"], "sampler")


def _keep(doc: dict, many: str, users: list, key: str) -> None:
    """`many` listesinde yalnızca `users`ın `key` ile gösterdikleri kalır."""
    used = sorted({user[key] for user in users if key in user})
    for user in users:
        if key in user:
            user[key] = used.index(user[key])
    if many in doc:
        doc[many] = [doc[many][i] for i in used]


def scale(doc: dict, blob: bytes, factor: float) -> bytes:
    """Ölçeği düğüme değil köşelere yazar; Godot'da her modelin ölçeği 1 kalır."""
    if factor == 1.0:
        return blob
    data = bytearray(blob)
    done = set()
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            index = prim["attributes"]["POSITION"]
            if index in done:
                continue
            done.add(index)
            acc = doc["accessors"][index]
            view = doc["bufferViews"][acc["bufferView"]]
            if view.get("byteStride", 12) != 12 or acc["componentType"] != 5126:
                raise ValueError("yalnızca sıkışık float konumlar destekleniyor")
            start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
            pos = np.frombuffer(data, "<f4", acc["count"] * 3, start)
            pos *= factor
            acc["min"] = pos.reshape(-1, 3).min(0).tolist()
            acc["max"] = pos.reshape(-1, 3).max(0).tolist()
    for node in doc["nodes"]:
        if "translation" in node:
            node["translation"] = [v * factor for v in node["translation"]]
    return bytes(data)


def save(path: Path, doc: dict, blob: bytes) -> None:
    """Yalnızca kullanılan veriyi yazar."""
    used = {a["bufferView"] for a in doc["accessors"] if "bufferView" in a}
    remap, views, out = {}, [], bytearray()
    for i, view in enumerate(doc["bufferViews"]):
        if i not in used:
            continue
        remap[i] = len(views)
        start = view.get("byteOffset", 0)
        views.append({**view, "buffer": 0, "byteOffset": len(out)})
        out += blob[start:start + view["byteLength"]]
        out += b"\0" * (-len(out) % 4)
    for acc in doc["accessors"]:
        if "bufferView" in acc:
            acc["bufferView"] = remap[acc["bufferView"]]
    doc["bufferViews"] = views
    doc["buffers"] = [{"byteLength": len(out)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    total = 12 + 8 + len(text) + 8 + len(out)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(
        struct.pack("<4sII", b"glTF", 2, total)
        + struct.pack("<I4s", len(text), b"JSON") + text
        + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))


def origins(doc: dict) -> list[list[float]]:
    """Her düğümün model uzayındaki yeri. Modellerde düğüm dönüşü yoktur."""
    out = [None] * len(doc["nodes"])
    children = {c for n in doc["nodes"] for c in n.get("children", [])}

    def visit(index: int, at: list[float]) -> None:
        node = doc["nodes"][index]
        out[index] = [a + b for a, b in zip(at, node.get("translation", [0, 0, 0]))]
        for child in node.get("children", []):
            visit(child, out[index])

    for i in range(len(out)):
        if i not in children:
            visit(i, [0, 0, 0])
    return out


def name_nodes(doc: dict, name: str) -> None:
    """Gövde düğümü dosyanın adını alır, parçaların adı küçük harfe döner."""
    children = {c for n in doc["nodes"] for c in n.get("children", [])}
    for i, node in enumerate(doc["nodes"]):
        node["name"] = node["name"].lower() if i in children else name


def view(doc: dict, blob, index: int) -> np.ndarray:
    """Erişicinin verisi, (n, bileşen). blob bytearray ise yazılabilir."""
    acc = doc["accessors"][index]
    source = doc["bufferViews"][acc["bufferView"]]
    start = source.get("byteOffset", 0) + acc.get("byteOffset", 0)
    kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[acc["componentType"]]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
    return np.frombuffer(blob, kind, acc["count"] * width, start).reshape(-1, width)


def components(points: np.ndarray, index: np.ndarray) -> list[np.ndarray]:
    """Aynı yerdeki köşeleri birleştirip ağı kopuk parçalara ayırır; her parçanın köşe numaraları."""
    _, same = np.unique(points.round(3), axis=0, return_inverse=True)
    same = same.ravel()
    parent = list(range(same.max() + 1))

    def find(a: int) -> int:
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for a, b, c in same[index].reshape(-1, 3):
        parent[find(a)] = find(b)
        parent[find(b)] = find(c)
    roots = np.array([find(i) for i in same])
    return [np.flatnonzero(roots == r) for r in np.unique(roots)]


def triangles(doc: dict, blob: bytes, node: int) -> np.ndarray:
    """Düğümün üçgenleri, model uzayında (n, 3, 3)."""
    out = []
    for prim in doc["meshes"][doc["nodes"][node]["mesh"]]["primitives"]:
        points = view(doc, blob, prim["attributes"]["POSITION"])
        out.append(points[view(doc, blob, prim["indices"]).ravel()].reshape(-1, 3, 3))
    return np.concatenate(out) + np.array(origins(doc)[node])


def describe(doc: dict) -> dict:
    """Boyut (x, y, z metre), en alt nokta ve üçgen sayısı."""
    low, high, tris = [1e9] * 3, [-1e9] * 3, 0
    for node, at in zip(doc["nodes"], origins(doc)):
        if "mesh" not in node:
            continue
        # İskeletli ağın köşeleri zaten model uzayındadır.
        base = [0, 0, 0] if "skin" in node else at
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            acc = doc["accessors"][prim["attributes"]["POSITION"]]
            tris += doc["accessors"][prim["indices"]]["count"] // 3
            for k in range(3):
                low[k] = min(low[k], base[k] + acc["min"][k])
                high[k] = max(high[k], base[k] + acc["max"][k])
    return {
        "size": [round(h - l, 3) for l, h in zip(low, high)],
        "bottom": round(low[1], 3),
        "triangles": tris,
    }

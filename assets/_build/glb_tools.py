"""GLB okuma, ölçekleme ve yazma. Yalnızca Python standart kitaplığı ve numpy ister."""
import base64
import json
import struct
from pathlib import Path

import numpy as np


def load(path: Path) -> tuple[dict, bytes]:
    raw = path.read_bytes()
    if raw[:4] == b"glTF":
        size = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + size])
        rest = raw[20 + size:]
        blob = rest[8:8 + struct.unpack_from("<I", rest)[0]] if rest else b""
        return doc, blob
    doc = json.loads(raw)
    uri = doc["buffers"][0]["uri"]
    if uri.startswith("data:"):
        return doc, base64.b64decode(uri.split(",", 1)[1])
    if "/" in uri or "\\" in uri:
        raise ValueError(f"beklenmeyen tampon yolu: {uri}")
    return doc, (path.parent / uri).read_bytes()


def share_texture(doc: dict, uri: str) -> None:
    """Gömülü dokuyu atar, bütün modellerin ortak kullandığı dosyaya bağlar."""
    for image in doc.get("images", []):
        image.pop("bufferView", None)
        image.pop("mimeType", None)
        image["uri"] = uri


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


def add_collision_suffix(doc: dict) -> None:
    """Godot '-col' ekini görünce durağan çarpışma gövdesini kendisi üretir."""
    for node in doc["nodes"]:
        if "mesh" in node and not node["name"].endswith("-col"):
            node["name"] += "-col"


def describe(doc: dict) -> dict:
    """Boyut (x, y, z metre), en alt nokta ve üçgen sayısı."""
    low, high, tris = [1e9] * 3, [-1e9] * 3, 0
    nodes = doc["nodes"]
    children = {c for n in nodes for c in n.get("children", [])}

    def visit(index: int, origin: list[float]) -> None:
        nonlocal tris
        node = nodes[index]
        at = [a + b for a, b in zip(origin, node.get("translation", [0, 0, 0]))]
        if "mesh" in node:
            # İskeletli ağın köşeleri zaten model uzayındadır.
            base = [0, 0, 0] if "skin" in node else at
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                acc = doc["accessors"][prim["attributes"]["POSITION"]]
                tris += doc["accessors"][prim["indices"]]["count"] // 3
                for k in range(3):
                    low[k] = min(low[k], base[k] + acc["min"][k])
                    high[k] = max(high[k], base[k] + acc["max"][k])
        for child in node.get("children", []):
            visit(child, at)

    for i in range(len(nodes)):
        if i not in children:
            visit(i, [0, 0, 0])
    return {
        "size": [round(h - l, 3) for l, h in zip(low, high)],
        "bottom": round(low[1], 3),
        "triangles": tris,
    }

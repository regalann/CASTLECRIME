class_name HangingMesh
extends RefCounted
## Tavandan sarkanların modelleri (assets/_build/hangings.py): kirişin altı y = 0'dır, en uzunu 1 m aşağı iner. Kiriş Z
## boyunca uzanır.

const LONGEST := 1.0

## Modelin adı türün adıdır: FISH -> decor/hang_fish.
static func build(kind: CastleTheme.Hanging) -> Mesh:
	return LowPoly.model(&"decor/hang_%s" % (CastleTheme.Hanging.find_key(kind) as String).to_lower())

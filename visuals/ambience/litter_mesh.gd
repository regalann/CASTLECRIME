class_name LitterMesh
extends RefCounted
## Yere dökülmüş küçük şeylerin modelleri (assets/_build/litter.py). Yere yatar, +Y yukarı.

static func build(kind: CastleTheme.Litter) -> Mesh:
	return LowPoly.model(StringName("decor/litter_%s" % (CastleTheme.Litter.find_key(kind) as String).to_lower()))

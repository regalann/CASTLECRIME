class_name LeftBehind
extends RefCounted
## Fırlatılan eşya kimsenin uzanamayacağı bir yerde mi kaldı: çatıda, yüksek bir çıkıntıda, dolabın arkasında?
## Alma kuralı `ItemHandle.offer`ınkidir. Durulacak yerler şatonun planından bulunur: oda zemini, merdiven ve
## üstüne çıkılabilen alçak mobilya. Gezinme haritası hazır olmalıdır.

const RINGS: Array[float] = [0.3, 0.6, 0.9, 1.2]   # m, denenen yerlerin eşyaya uzaklığı
const AROUND := 16
const CLIMB := 0.47      # m, kat düzleminden bu kadar yükseğe zıplanır; duvarların eteği bundan yüksektir
const STAIRS_RUN := 6.0    # m, merdivenin yatay boyu; `Stairs.pos` ortasıdır
const STAIRS_HALF := 1.3   # m, korkuluklar arasının yarısı
const SURFACES := 4      # bir noktada üst üste en çok bu kadar yüzeye bakılır
const LIFTS: Array[float] = [0.05, 0.25, 0.45]   # m, gövde zemine değmesin; merdivende yuvarlak ayak yokuşun üstünde kalır

## crew: kaç kişiler. Ekip ne kadar kalabalıksa birini o kadar uzatabilir; tek kişinin boyu değişmez.
static func can_reach(castle: Level, grab: Vector3, half_width: float, crew: int) -> bool:
	var space := castle.get_world_3d().direct_space_state
	var arm := InteractTuning.ARM + maxf(half_width - 0.2, 0.0)
	for ring: float in RINGS + [arm - 0.02]:
		for n in AROUND:
			var at := grab + Vector3(ring, 0.0, 0.0).rotated(Vector3.UP, TAU * n / AROUND)
			for ground in _grounds(castle, space, at, HeightRules.reach(HeightRules.tallest_possible(crew))):
				var feet := Vector3(at.x, ground, at.z)
				if _takes(space, feet, grab, crew) and _walks_in(castle, space, feet, crew):
					return true
	return false

## Bu noktada basılabilecek yükseklikler.
static func _grounds(castle: Level, space: PhysicsDirectSpaceState3D, at: Vector3, reach: float) -> Array[float]:
	var out: Array[float] = []
	var from := at.y + InteractTuning.REACH_DOWN
	var lowest := at.y - reach
	for i in SURFACES:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, from, at.z),
				Vector3(at.x, lowest, at.z), BodyTuning.LAYER_WORLD))
		if hit.is_empty():
			break
		if hit.normal.y > 0.6 and _is_walked(castle, castle.to_local(hit.position)):
			out.append(hit.position.y)
		from = hit.position.y - 0.02
	return out

static func _is_walked(castle: Level, at: Vector3) -> bool:
	var storey := floori((at.y + 0.1) / LevelLayout.STOREY)   # döşemenin alt yüzü kat düzleminin 0,2 m altındadır
	var on_floor := castle.layout.has_floor(storey, floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL)) \
			and at.y - storey * LevelLayout.STOREY < CLIMB
	return on_floor or castle.layout.stairs.any(func(s: LevelLayout.Stairs) -> bool: return is_on(s, at))

## Basamakların üstünde mi? Korkuluk ve merdivenin yanındaki çıkıntılar sayılmaz.
static func is_on(stairs: LevelLayout.Stairs, at: Vector3) -> bool:
	var ahead := ((stairs.top - stairs.bottom) * Vector3(1.0, 0.0, 1.0)).normalized()
	var off := at - stairs.pos
	var along := off.dot(ahead)
	var step := LevelLayout.STOREY * (along / STAIRS_RUN + 0.5)
	return absf(along) < STAIRS_RUN * 0.5 and absf(off.dot(ahead.cross(Vector3.UP))) < STAIRS_HALF and absf(off.y - step) < 0.4

## Ekipten biri burada durup eşyayı alabilir mi? Yetecek en kısa boyla, sonra engelin üstünden görecek boylarla.
static func _takes(space: PhysicsDirectSpaceState3D, feet: Vector3, grab: Vector3, crew: int) -> bool:
	var tallest := HeightRules.tallest_possible(crew)
	var needed := grab.y - feet.y - Tuning.REACH_ABOVE_HEAD - InteractTuning.REACH_SLACK
	if needed > tallest:
		return false
	var heights: Array[float] = [Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE * BodyTuning.CROUCH_RATIO]
	if crew > 1:
		heights = [maxf(needed, Tuning.HEIGHT_MIN), Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, tallest]
	var by_hand := not TransferRules.wall_between(space, Vector3(feet.x, grab.y, feet.z), grab)
	for height in heights:
		if height >= needed and (by_hand or not TransferRules.wall_between(space, feet + Vector3.UP * (height - BodyTuning.EYE_BELOW_TOP), grab)) \
				and _fits(space, feet, height):
			return true
	return false

## Sığdığı yere girebilir mi? Dolabın ya da çuvalların arkasında kapalı kalan boşlukta cüceye yer olur ama yol olmaz.
## İçeri kısa girilir, boy orada uzar.
static func _walks_in(castle: Level, space: PhysicsDirectSpaceState3D, feet: Vector3, crew: int) -> bool:
	var open := NavigationServer3D.map_get_closest_point(castle.nav_region.get_navigation_map(), feet)
	var query := _body(Tuning.HEIGHT_MIN if crew > 1 else Tuning.HEIGHT_BASE, Tuning.HEIGHT_MIN if crew > 1 else Tuning.HEIGHT_BASE * BodyTuning.CROUCH_RATIO)
	var middle: float = query.shape.height * 0.5
	query.motion = Vector3(open.x - feet.x, 0.0, open.z - feet.z)
	for lift in LIFTS:
		query.transform.origin = feet + Vector3.UP * (lift + middle)
		if space.intersect_shape(query, 1).is_empty() and space.cast_motion(query)[0] >= 1.0:
			return true
	return false

static func _fits(space: PhysicsDirectSpaceState3D, feet: Vector3, height: float) -> bool:
	var query := _body(height, height)
	var middle: float = query.shape.height * 0.5
	for lift in LIFTS:
		query.transform.origin = feet + Vector3.UP * (lift + middle)
		if space.intersect_shape(query, 1).is_empty():
			return true
	return false

## Boyu height olanın, o an tall kadar uzanan gövdesi.
static func _body(height: float, tall: float) -> PhysicsShapeQueryParameters3D:
	var body := CylinderShape3D.new()
	body.radius = MovementRules.by_height(height, BodyTuning.RADIUS) - 0.01
	body.height = tall - LIFTS[0]
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = BodyTuning.LAYER_WORLD
	return query

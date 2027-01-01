extends TestCase
## Çarpışması olmayan süs oyuncunun gözüne girmez. Göz duvara, çitin ucuna gövdenin yarıçapı kadar sokulur; kısa oyuncuda
## bu bir karıştan azdır. Kamera kendine `NEAR`dan yakın olanı çizmez, direğin içi görünürdü. Avluda zıplayanınkine de bakılır.
## Çömelen en kısa oyuncunun gözü direklerin dibine iner; orada aranmaz.

const NEAR := 0.045     # m
const STEP := 0.02      # m
const TALL := 1.55      # m, korkuluk direğinin süsünün tepesi
## Duvar parçasının bittiği yer (m) ve yanındakinin süpürgeliğinin çıkıntısı; gövdeyi direğin dış yanından uzak tutar.
const EDGE := CastlePaint.TILE / 2.0
const SKIRTING := 0.25
const BARS := 0.05      # m, hücre parmaklığının çarpışmasının yarı kalınlığı
const HEDGE := Vector2(1.0, 0.27)   # m, çitin çarpışmasının yarısı
const WELL := 0.80      # m, kuyunun bileziğinin çarpışması
const POST := Vector2(0.88, 0.08)   # m, kuyunun direklerinin çarpışmasının dış kenarı
const ROOF := Vector2(1.15, 0.80)   # m, kuyunun çatısının çarpışmasının yarısı
const UNDER_ROOF := 2.05 - BodyTuning.EYE_BELOW_TOP  # m, başı çatıya değmeyenin gözü; daha uzunu çatı dışarıda tutar
const OVER_WELL := 2.60 # m, kuyunun saçağının epeyce üstü

## Göz `eye` yükseklikteyken `room(nokta, yarıçap)`: modelin o noktasına en az bu kadar yaklaşılır (m).
func _keeps_off(key: StringName, room: Callable, body_at := _standing, top := TALL, low := Tuning.HEIGHT_MIN - BodyTuning.EYE_BELOW_TOP) -> void:
	var scene := LevelKit.create(key)
	var faces := PackedVector3Array()
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		faces.append_array(part.transform * part.mesh.get_faces())
	scene.free()
	var bad: Array[String] = []
	var eye := low
	while eye < top:
		var body: float = body_at.call(eye)
		var least := INF
		for i in range(0, faces.size(), 3):
			var cut: Array[Vector2] = []
			for k in 3:
				var a := faces[i + k]
				var b := faces[i + (k + 1) % 3]
				if (a.y - eye) * (b.y - eye) < 0.0:
					var on := a.lerp(b, (eye - a.y) / (b.y - a.y))
					cut.append(Vector2(on.x, on.z))
			if cut.size() == 2:
				for at: Vector2 in [cut[0], cut[0].lerp(cut[1], 0.5), cut[1]]:
					least = minf(least, room.call(at, body))
		if least < NEAR:
			bad.append("%.2f m yukarıda %.3f m kalıyor" % [eye, least])
		eye += STEP
	check("%s: %s" % [key, bad.slice(0, 3)], bad.is_empty())

## Gözü ayaktayken o yükseklikte olanın yarıçapı (m).
func _standing(eye: float) -> float:
	return MovementRules.by_height(eye + BodyTuning.EYE_BELOW_TOP, BodyTuning.RADIUS)

## Gözü o yüksekliğe zıplayarak da olsa çıkan en ince gövdenin yarıçapı (m).
func _jumping(eye: float) -> float:
	var height := Tuning.HEIGHT_MIN
	while height - BodyTuning.EYE_BELOW_TOP + MovementRules.jump_height(height) < eye:
		height += 0.01
	return MovementRules.by_height(height, BodyTuning.RADIUS)

## Çitin bittiği yerde direğin ortasına kadar sokulunur.
func test_railing_posts() -> void:
	for day in range(2, Castles.count() + 1):
		_keeps_off(Railings.part(CastleThemes.for_day(day), "_post"), func(at: Vector2, body: float) -> float:
			return body - maxf(absf(at.x), absf(at.y)))

## Çift kapının direkleri dümdüz duvardadır. Tek kapınınkiler süpürgeliğin üstündedir, oraya göz giremez.
func test_double_door_posts() -> void:
	for day in range(1, Castles.count() + 1):
		_keeps_off(Doorcases.part(CastleThemes.for_day(day), LevelLayout.Edge.WIDE), func(at: Vector2, body: float) -> float:
			var side := maxf(absf(at.x) - (EDGE - body), 0.0)
			return minf(Vector2(side, maxf(body - at.y, 0.0)).length() if side == 0.0 or at.y < body else side, SKIRTING + body - at.y))

## Hücrenin parmaklığı incedir, oyuncu dibine kadar sokulup bakar; kapının kilidi ve tutsağın bardağı da gözüne girmez.
func test_cell_bars() -> void:
	_keeps_off(&"structure/dungeon_cell_door", func(at: Vector2, body: float) -> float: return BARS + body - absf(at.y))

## Avlunun çitiyle kuyusuna oyuncu çarpışmalarının dibine kadar sokulur.
func test_garden_pieces() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		for hedge in theme.hedges:
			_keeps_off(StringName("structure/" + hedge), func(at: Vector2, body: float) -> float:
				return body - maxf(absf(at.x) - HEDGE.x, absf(at.y) - HEDGE.y), _jumping)
		_keeps_off(StringName("structure/" + theme.well), func(at: Vector2, body: float) -> float:
			return body - minf(at.length() - WELL, (at.abs() - POST).max(Vector2.ZERO).length()), _jumping, UNDER_ROOF)
		_keeps_off(StringName("structure/" + theme.well), func(at: Vector2, body: float) -> float:
			return body - (at.abs() - ROOF).max(Vector2.ZERO).length(), _jumping, OVER_WELL, UNDER_ROOF)

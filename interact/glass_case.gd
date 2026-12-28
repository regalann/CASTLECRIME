class_name GlassCase
extends Interactable
## Kristal vitrin. İçindekilere cam kırılmadan uzanılmaz. İnce ses camı sessizce çatlatır; fırlatılan
## eşya da kırar ama çok gürültü çıkarır ve içindekilerin değerini yarıya indirir.

enum { WHOLE, RINGING, BROKEN }

const PANE := Vector3(0.76, 0.8, 0.76)   # modelin camı
const HIT_MARGIN := 0.3                  # m

var marker: LevelMarker

var _voice := VoiceLock.new(&"thin")
var _size := PANE
var _body := StaticBody3D.new()
var _shape := CollisionShape3D.new()
var _glass: Node3D
var _model := "glass_case"

func setup(hazard: LevelMarker, day: int) -> void:
	marker = hazard
	_size.x = 0.3 + 0.5 * maxi((hazard.settings.loot as Array).size(), 1)
	if Castles.for_day(day).id == &"ice_castle":
		_model = "glass_case_ice"

func _ready() -> void:
	var scene := (load("res://assets/obstacles/%s.glb" % _model) as PackedScene).instantiate()
	_glass = scene.find_child("glass", true, false)
	_glass.get_parent().remove_child(_glass)
	_glass.owner = null
	scene.free()
	for solid in _glass.find_children("*", "CollisionObject3D", true, false):
		solid.free()
	_glass.position = Vector3.ZERO
	_glass.scale = Vector3(_size.x / PANE.x, 1.0, 1.0)
	add_child(_glass)
	_glass.set_meta(&"sound", "glass/ring")
	var box := BoxShape3D.new()
	box.size = _size
	_shape.shape = box
	_shape.position.y = _size.y * 0.5
	_body.collision_layer = BodyTuning.LAYER_DOOR
	_body.collision_mask = 0
	_body.add_child(_shape)
	add_child(_body)
	EventBus.noise_made.connect(_on_noise)
	for item in hub.items.all():
		item.impacted.connect(_on_impact.bind(item))

func contents() -> Array[GameItem]:
	var out: Array[GameItem] = []
	for id: int in marker.settings.loot:
		var item := hub.items.item(ItemWorld.SOURCES[&"level_loot"] + id)
		if item:
			out.append(item)
	return out

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	if state == BROKEN or InteractRules.flat_distance(body.global_position, global_position) > InteractTuning.ARM + _size.x * 0.5 + slack \
			or absf(body.global_position.y - marker.floor_y) > InteractTuning.REACH_DOWN:
		return null
	var o := InteractOffer.new(InteractOffer.TAKE, &"GLASS")
	o.aimed(global_position + Vector3.UP * _size.y * 0.4, InteractTuning.AIM_SPOT)
	return o.block(InteractOffer.NEEDS_THIN_VOICE, _voice.needed_height())

func _on_noise(at: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if kind != EventBus.NoiseKind.VOICE or state == BROKEN or not hub.is_host():
		return
	var body := hub.body_of(peer_id)
	if body and absf(at.y - global_position.y) < 3.0:
		_voice.hear(InteractRules.flat_distance(at, global_position), loudness, body.height)

func _physics_process(delta: float) -> void:
	if state == BROKEN or not hub.is_host() or not hub.is_open:
		return
	if _voice.tick(delta):
		_shatter()
	else:
		hub.set_state(key, RINGING if _voice.heard() == VoiceLock.Heard.RIGHT else WHOLE)

func _on_impact(speed: float, item: GameItem) -> void:
	if state == BROKEN or not hub.is_host() or item.state != GameItem.State.LOOSE or speed < InteractTuning.BREAK_SPEED:
		return
	var at := to_local(item.global_position)
	if not AABB(Vector3(-_size.x * 0.5, 0.0, -_size.z * 0.5), _size).grow(HIT_MARGIN).has_point(at):
		return
	for inside in contents():
		hub.items.set_value(inside, roundi(inside.value * CastleTuning.GLASS_BREAK_VALUE))
	EventBus.noise_made.emit(global_position, CastleTuning.GLASS_BREAK_NOISE, EventBus.NoiseKind.OBSTACLE, 0)
	_shatter()

func _shatter() -> void:
	hub.set_state(key, BROKEN)
	EventBus.obstacle_state_changed.emit(marker.id, marker.tag, BROKEN)

func on_state_changed(sudden: bool) -> void:
	if state == RINGING:
		_glass.add_to_group(&"sound_source")
	else:
		_glass.remove_from_group(&"sound_source")
	if state != BROKEN:
		return
	_shape.set_deferred(&"disabled", true)
	_glass.hide()
	var shards: Node3D = (load("res://assets/obstacles/glass_broken.glb") as PackedScene).instantiate()
	for solid in shards.find_children("*", "CollisionObject3D", true, false):
		solid.free()
	shards.position.y = marker.floor_y - marker.position.y
	add_child(shards)
	if not sudden:
		hub.play(&"glass/crack", global_position)

func _process(_delta: float) -> void:
	_glass.position.x = sin(Time.get_ticks_msec() * 0.09) * 0.006 if state == RINGING else 0.0

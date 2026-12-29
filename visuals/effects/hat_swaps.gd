class_name HatSwaps
extends Node3D
## Askıdan şapka seçilince başın çevresinde küçük bir "puf" ve birkaç yıldız: eski şapka onun içinde yenisine döner.
## Seçimi `lobby_changed` gelince `Net.players[...].hat` ile son görüleni karşılaştırarak anlar.

const PUFF := Color(1.0, 0.97, 0.9, 0.7)
const STAR := Color("ffd83a")

var _worn: Dictionary[int, int] = {}    # oyuncu -> şapkası

func _ready() -> void:
	EventBus.lobby_changed.connect(_on_lobby_changed)
	_on_lobby_changed()

func _on_lobby_changed() -> void:
	var before := _worn
	_worn = {}
	for peer_id: int in Net.players:
		_worn[peer_id] = Net.players[peer_id].hat
		if before.get(peer_id, _worn[peer_id]) != _worn[peer_id]:
			_swap(peer_id)

func _swap(peer_id: int) -> void:
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		var view := WorldEffects.view_of(who) if who.get(&"peer_id") == peer_id else null
		if view:
			var head := view.bone_socket(&"Head").global_transform
			play(self, head * Vector3(0.0, BodyStretch.HEAD, 0.0), snappedf(maxf(view.girth, 0.3), 0.25))

## `at`: başın tepesi.
static func play(parent: Node, at: Vector3, size: float) -> void:
	Particles.puff(parent, at, 9, 0.32 * size, PUFF, 1.5 * size)
	Particles.burst(parent, at + Vector3.UP * 0.12 * size, 7, 0.8, Particles.star_mesh(0.05 * size), STAR, 1.7 * size, 3.0)

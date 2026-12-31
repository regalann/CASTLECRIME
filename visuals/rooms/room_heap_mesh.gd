class_name RoomHeapMesh
extends RefCounted
## Gevşek yığınların modelleri (assets/_build/heaps.py, room_things.py, sea_things.py). Başlangıç yığının ortası, yerde; -Z duvara bakar.

## Yığının tuttuğu yer; saplanmış kürek, bayrak ve kepçe biraz üstüne çıkar.
const BOX := AABB(Vector3(-0.78, 0.0, -0.32), Vector3(1.56, 0.24, 0.92))
const MODELS: Dictionary[RoomSets.Heap, StringName] = {
	RoomSets.Heap.COAL: &"decor/heap_coal", RoomSets.Heap.GRAIN: &"decor/heap_grain", RoomSets.Heap.STRAW: &"decor/heap_straw",
	RoomSets.Heap.SHAVINGS: &"decor/heap_shavings", RoomSets.Heap.SAND: &"decor/heap_sand", RoomSets.Heap.SNOW: &"decor/heap_snow",
	RoomSets.Heap.VEGETABLES: &"decor/heap_vegetables", RoomSets.Heap.FLOUR: &"decor/heap_flour", RoomSets.Heap.FLOWERS: &"decor/heap_flowers",
	RoomSets.Heap.BOOKS: &"decor/heap_books", RoomSets.Heap.CLOTHES: &"decor/heap_clothes", RoomSets.Heap.LUGGAGE: &"decor/heap_luggage",
	RoomSets.Heap.ARMS: &"decor/heap_arms", RoomSets.Heap.TOYS: &"decor/heap_toys", RoomSets.Heap.CORAL: &"decor/heap_coral",
	RoomSets.Heap.ESCAPE: &"decor/heap_escape",
}

static func build(kind: RoomSets.Heap) -> Mesh:
	return LowPoly.model(MODELS[kind])

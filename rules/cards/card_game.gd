@abstract class_name CardGame
extends RefCounted
## Bir el kâğıt oyunu. Ağdan ve sandalyelerden habersizdir: oyuncular 0'dan başlayan sıradır.
## Bir hamle tek sayıdır; ne demek olduğunu oyunun kendisi bilir (kâğıt, ihale, koz).

## Hamlesi beklenen oyuncu; el bitince -1.
var turn := 0
## Oyuncu -> elindeki kâğıtlar.
var hands: Array[Array] = []


func is_over() -> bool:
	return turn < 0


## Sıradaki oyuncunun yapabileceği hamleler.
@abstract func moves() -> Array[int]
## Sıradaki oyuncunun hamlesi. Kurala uymuyorsa hiçbir şey değişmez, false döner.
@abstract func play(move: int) -> bool
## Misafirin ya da dalıp giden oyuncunun yerine oynanacak hamle. Yalnızca o oyuncunun görebildiğine bakar.
@abstract func suggest() -> int
## Oyuncu başına puan; el bitince kesinleşir.
@abstract func scores() -> Array[int]
## Herkesin gördüğü masa. Kapalı kâğıtlar burada yer almaz.
@abstract func table() -> Dictionary


func hand(player: int) -> Array[int]:
	var out: Array[int] = []
	out.assign(hands[player])
	return out


## En yüksek puanlılar; el bitmediyse boş.
func winners() -> Array[int]:
	var out: Array[int] = []
	if is_over():
		var points := scores()
		out.assign(range(points.size()).filter(func(i: int) -> bool: return points[i] == points.max()))
	return out

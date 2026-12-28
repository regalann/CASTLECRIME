# levels/: şato

| Dosya | İçindeki |
|---|---|
| `castle.tscn` | Zemin kat |
| `small_room.tscn` | Birinci hedef için tek oda: iki oyuncu, iki yüksek eşya, bir alçak geçit |
| `layouts/` | Planlar: odalar, kapılar, mobilya, noktalar. Yerleşimi değiştirmek için burayı düzenle |
| `level.gd` | Plandan geometri, çarpışma, yürünebilir alan ve noktaları kurar |
| `docs/plan.md` | Kat planı, gerekçeler ve diğer sistemlerin kullanımı |

Godot'da sahneyi açıp F6'ya bas: WASD yürü, Shift koş, C çömel, fareye tıkla ve bak, Esc bırak. Kimse kendi başına uzayamaz: yanındaki mavi arkadaşa Q ile boy verir, E ile ondan alırsın; F onu yanına çağırır. Deneme oyuncuları, ışık ve etiketler yalnızca böyle açılınca gelir.

Test: `tests/run.sh test_castle`

# levels/: şatolar

| Dosya | İçindeki |
|---|---|
| `castles/castle_XX.gd` | Bir günün planı: odalar, geçişler, mobilya, eşya, engeller. Yerleşimi değiştirmek için burayı düzenle |
| `castles/castle_XX.tscn` | O planı açan sahne |
| `castles/castle_list.gd` | Hangi gün hangi şato: `CastleList.scene_for_day(day)` sahne yolunu verir |
| `castles/hideout.gd`, `.tscn` | Hırsızların üssü, eski değirmen: `CastleList.HIDEOUT`. Eşyası ve engeli yoktur, durak noktaları vardır |
| `small_room.tscn` | Deneme odası: yüksek eşyalar, bir alçak geçit, bir merdiven |
| `level_layout.gd` | Plan dili: `room`, `floor_plan`, `door`, `stairs_up`, `shelf_loot`, `treasure`, `hang`, `hazard`... |
| `level.gd` | Plandan sahneyi, yürünebilir alanı ve noktaları kurar |
| `level_kit.gd` | `assets/` modellerini açar, ölçer |
| `docs/plan.md` | Şatoların fikri, nokta türleri ve engel ayarları; yanında her şatonun planı |

Godot'da sahneyi açıp F6'ya bas: WASD yürü, Shift koş, C çömel, fareye tıkla ve bak, Esc bırak. Kimse kendi başına uzayamaz: yanındaki mavi arkadaşa Q ile boy verir, E ile ondan alırsın; F onu yanına çağırır. Deneme oyuncuları, etiketler ve kırmızı engel alanları yalnızca böyle açılınca gelir.

## Yeni şato

1. `castles/castle_XX.gd` içinde `_define` yaz: önce odalar, sonra harfli kat planı, sonra geçişler, en son eşyalar ve `patrol`.
2. Aynı adla `.tscn` aç, `castle_list.gd` listesine ve `tests/test_castles.gd` içine birer satır ekle.
3. `tests/run.sh test_castles` hatayı oda ve eşya adıyla söyler: kapı önünü kapatan dolap, gidilemeyen eşya, yanındaki masadan alınabilen yüksek raf, eksik engel, boy aktarmadan biten gün.

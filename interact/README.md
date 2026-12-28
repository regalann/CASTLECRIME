# interact/: eşya, envanter, saklanma, kapı, zindan

Deneme: `interact/demo/interact_demo.tscn` (E al, sol tık fırlat veya sütü koy, G yavaşça bırak, 1-3 cep, sağ tık boy ver, Tab öbür hırsız, K kedi çarptı, Y sahip yakaladı).
Test: `tests/run.sh interact/`

## Oyun sahnesine takmak

`gameplay/main/world.tscn` içindeki `Interaction` düğümüdür (betiği `interact/interaction.gd`). Yolu her makinede aynı olmalıdır. Başka bağlantı gerekmez: şatoyu `castle_ready` ile kurar, soygunda çalışır, yerel oyuncuyu gövdesindeki `PlayerRig`'den, eşya ve saklanma noktalarını `LevelMarker` gruplarından bulur.

## Kurallar

- **Uzanma yerden ölçülür.** Oyuncu şatonun zeminine basmalı. Zıplamak, arkadaşının ya da bir eşyanın üstüne çıkmak uzanmayı artırmaz; yüksek eşya için boy istemek gerekir.
- **Envanter:** 3 cep, bir de eller. Büyük eşya iki eli de doldurur, ağırlığı kadar yavaşlatır; elindeyken başka bir şey alınmaz, yüzmeye başlayınca düşer.
- **Bırakmak ve fırlatmak:** G sessizce önüne koyar. Sol tık fırlatır: ses çıkarır, kırılgan eşyanın değerini yarıya indirir (en az beşte biri kalır). Arabanın alanına düşen eşya sayılır, üstündekiler orada E ile yüklenir.
- **Süt:** sol tık önüne koyar. Konan süt geri alınmaz.
- **Saklanma:** bir yere bir kişi. Boyu sığmayan giremez. Büyük eşya dışarıda kalır. Perdenin altından ayakkabılar görünür.
- **Zindan:** yakalananın bütün eşyaları olduğu yere düşer. Kapıyı dışarıdan bir arkadaşı 1,5 saniye basılı tutarak açar. Oyundan çıkıp girmek kurtarmaz.
- **Kapılar** kapalı başlar. Kapalı kapı oyuncuyu, eşyayı ve görüşü keser; kediye ve sahibe kendiliğinden açılır.

Bu listedeki her sayı ve "bir yere bir kişi", "kapalı başlar" gibi seçimler varsayımdır [V]; sayılar `interact_tuning.gd` içinde.

## Dosyalar

| Dosya | İçindeki |
|---|---|
| `interaction.gd` | Tek giriş düğümü: kurulum, istemci istekleri, durumların taşınması |
| `interactor.gd` | Yerel oyuncunun nişanı, ipucu ve tuşları |
| `interactable.gd`, `interact_offer.gd` | E ile kullanılan şeylerin temeli ve önerisi. İpucu ile host kararı aynı hesaptır |
| `interact_rules.gd` | Uzanma, nişan, yere bırakma, kırılma hesapları |
| `item_world.gd`, `game_item.gd`, `item_handle.gd`, `van_load.gd` | Eşyalar, envanter, araba |
| `item_catalog.gd` | Etiketten model ve ağırlık. `assets/loot/<etiket>.glb` varsa satır gerekmez |
| `hiding.gd`, `hide_spot.gd` | Saklanma |
| `door.gd`, `cell_door.gd`, `jail.gd` | Kapılar ve zindan |

Yeni bir şey eklemek (kol, kapak, vitrin): `Interactable`'ı genişlet, `offer()` ve `perform()` yaz, `Interaction.add_thing()` ile kaydet. Durumunu `set_state()` ile değiştirirsen her makineye ve sonradan katılana kendiliğinden gider.

## Diğer masalarla anlaşma

| Sinyal | |
|---|---|
| `interact_target_changed`, `interact_progress_changed`, `inventory_changed`, `item_broken` | Her makinede yerel yayılır, ağ taşımaz. Anahtarlar `interact_offer.gd` içinde; konular `ITEM_<ETİKET>`, `HIDE_<ETİKET>`, `DOOR`, `CELL_DOOR`, `VAN`. |
| `item_picked_up`, `item_dropped`, `item_secured`, `hide_entered`, `hide_exited`, `player_freed` | Host'ta bir kez yayılır, istemcilere `EventRelay` götürür. |
| `bait_placed` | Yalnızca host'ta. Yiyen canlı bitirince `bait_finished` yayar, kap boşalır. |
| `drop_forced(peer_id)` | Bir engel oyuncuya elindekini düşürtür. Cepteki öbür eşyalar kalır. |
| `player_caught(peer_id)` | `ai/` yayar. Saklandığı yerden çıkarmak, eşyaları düşürmek ve hücreye taşımak burada olur. |

- **Eşya numarası:** ganimette nokta kimliği + 1, araçlarda (süt) nokta kimliği + 1000.
- **Saklanan gövde** noktanın ön yüzündedir, görünmez ve çarpmaz; fizik işlemi durur, `body_height` o yerin göz hizasına iner.
- **Kapı kanadı** çarpışma katmanı 8'dedir (bit değeri), noktanın +Z tarafına açılır. `creatures` grubundaki canlı 1,3 m yaklaşınca açılır.
- **Dolap ve sandık kapakları:** `LevelMarker` altındaki `wardrobe_door_left/right` ve `chest_lid` düğümleri bulunursa oynatılır.
- **Eşya gövdeleri** alınabilir oldukları sürece `loot_items` grubundadır; `item_id` ve `tag` taşır.

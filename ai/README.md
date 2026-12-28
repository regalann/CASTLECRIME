# ai/: kedi, şato sahibi ve öteki canlılar

Oyun sahnesine tek düğüm konur: `ai/creatures.tscn`. Adı ve yolu her makinede aynı olmalıdır. Yanında `Castles` (CastleLoader) varsa onu kendisi bulur; `castle_ready` gelince canlıları doğurur, soygun başlayınca uyandırır. Kararı yalnızca host verir.

| Dosya | İçindeki |
|---|---|
| `creatures.gd` | Doğurma, gürültüyü dağıtma, yemler, istemcilere yer ve hareket gönderme |
| `creature.gd` | Ortak gövde: yol bulma, zemine basma, görüş çizgisi. Yeni canlı bunu genişletir. |
| `cat.gd` (`CastleCat`), `castle_owner.gd` | Kedi ve şato sahibi |
| `obstacle_creature.gd` | Öteki canlıların ortak alanları: `obstacle_id`, `tag`, `state` |
| `goose_flock.gd`, `goose.gd` | Kaz sürüsünün kararı ve tek kaz |
| `creature_ear.gd` | Duyduklarını biriktiren kulak |
| `thief_watch.gd` | Kim ortada, kim saklı, kim zindanda |
| `creature_tuning.gd` | Davranış sayıları [V]. Ortak olanlar `core/tuning.gd` içindedir. |
| `demo/ai_demo.tscn` | Denemek için (F6): üç hırsız, yemler, saklanma, bağırma. Başka gün: `godot --path . res://ai/demo/ai_demo.tscn -- --day=2` |

Test: `tests/run.sh ai/`

## Kedi

- Yanındaki adımı ve konuşmayı biriktirir. Tek yürüyen geçer; beş yürüyen, bir koşan veya bir iki saniye konuşan uyandırır.
- En yakın hırsızı kovalar: yürüyeni yakalar, koşan kurtulur. Yakalayınca elindekini düşürtür ve miyavlar (gürültü 14). 22 saniyede yorulur, yatağına döner.
- 2,20 m ve üstü, ayakta duran biri 4 m'ye girince uyurken bile kaçar, 20 saniye saklanır, döner. Çömelen uzun onu korkutmaz.
- 6 m yakınına konan süte gider, 45 saniye hiçbir şeye aldırmaz. Uzağa konan süt yerde bekler.

## Şato sahibi

- Sayaç dolunca uyanır, 4 saniyede kalkar (kalkarken kimseyi görmez) ve onu uyandıran sesin yerine gider. Kapısının önündekini 4, uzak odadakini 8-15 saniyede bulur; saklanma zamanı budur.
- 90 saniye oda oda arar; yolda duyduğu sese sapar. Fısıltıyı ve çömelerek yürümeyi ancak dibinde duyar.
- 2,70'i 16 m'den, 1,85'i 12 m'den, 1,00'i ve çömelen 1,85'i 9 m'den görür. Uzaktakini fark etmesi bir saniye sürer.
- Kovalarken 4,4 m/sn koşar. Boyu 2,22 m ve üstü olan kaçamaz, boyunu geri vermesi gerekir.
- **Saklanan ve susan bulunmaz.** Bulunma yolları: girerken görülmek, içeride konuşmak, perde (ayakları 3,5 m'den görünür), kovalanırken onu kaybettiği yerin 2,5 m yakınındaki dolaba girmek.
- Boş dolaplara da eğilip bakar. Dolu ama şüphelenmediği dolabı açmaz.
- Süre bitince yatağına yürür. Yatınca `owner_state_changed(SLEEPING)` yayar, sayacı `rules/` sıfırlar. Dönerken gördüğünü yine kovalar.

## Kazlar (2. şato)

- Beş kaz avluda elebaşının arkasında gezer. Yürüyene karışmazlar.
- Avluda koşana 0,2 saniyede başlarını kaldırır, 0,8 saniyede peşine takılırlar. Her kaz saniyede bir bağırır; koşmayı sürdüren sayacı 29 saniyede doldurur. 3 saniye koşmayınca, saklanınca veya avludan çıkınca yatışırlar.
- 1,40 m ve altından kaçarlar ve onu kovalamazlar. Arkalarından yürüyen kısa oyuncu onları kümese sokar; sürgü kapanınca içeridekiler kilitli kalır, kapanmazsa 12 saniye sonra çıkarlar.
- 14 m yakına, avluya veya kümese konan mısırı 30 saniye yerler, o sırada kimseye aldırmazlar.

## Öteki masalarla anlaşma

| Yön | Sinyal |
|---|---|
| Dinleriz | `castle_ready`, `phase_changed`, `noise_made`, `noise_meter_changed` (dolunca uyanır), `noise_mask_changed` (açıkken sağırdırlar), `hide_entered`/`hide_exited` (`spot_id`, `LevelMarker` HIDE kimliğidir), `player_freed`, `player_rejoined` |
| `bait_placed(id, kind, konum)` | `interact/` yayar. Kedi `&"milk"`, kazlar `&"corn"` ile ilgilenir. Biri geri alınırsa `item_picked_up` yeter. |
| `switch_changed(hazard_id, tag, on, switch_id)` | `interact/` yayar: `geese` için `on`, kümesin sürgüsü kapalı demektir. |
| `bait_finished(id)` | Biz yayarız; kabı `interact/` boşaltır. |
| `drop_forced(peer_id)` | Biz yayarız; elindekini `interact/` düşürür. |
| `player_caught(peer_id)` | Biz yayarız; saklandığı yerden çıkarmak ve zindana taşımak `interact/` işidir. |
| `noise_made(..., OBSTACLE, 0)` | Biz yayarız: kazların bağırışı, kaz başına saniyede 1,5. |
| `cat_state_changed`, `owner_state_changed`, `obstacle_state_changed` | Değiştiği anda. Şato kurulunca başlangıç durumu da yayılır, soygun sürerken katılan istemcide son bilinen durum. |

- **Gruplar:** hepsi `creatures`, kediler ayrıca `cats`, sahip `castle_owner`, ötekiler `obstacles` (sürünün üyeleri aynı `obstacle_id` ve `state` değerini taşır). `state` alanı her makinede doğrudur.
- **Görüntü:** `animation/cat_view.tscn` ve `owner_view.tscn` varsa kendiliğinden eklenir, yoksa düz model. `look_at_point`, `pounce`, `peek`, `catch_player`, `honk`, `peck` çağrıları her makinede oynar.
- **Kapılar:** canlılar gezinme ağıyla yürür, hiçbir gövdeye çarpmaz. Kapalı kanat katman 8'de ise görüşü keser.
- **Ağ:** yerler 4. kanaldan saniyede 20 kez, yalnızca şatosunu kurmuş istemcilere gider. İki süreçli deneme: `tests/test_two_machines.gd`.

## Durumların anlamı

| Kedi | |
|---|---|
| `SLEEPING` | Yatağında uyur |
| `STIRRING` | Yatağında kulak kabartır ya da uykulu uykulu yatağına yürür (hızından ayrılır) |
| `CHASING` | 0,7 sn gerinir, sonra koşar. Yakalayınca 4 sn oturur; `pounce` o an çağrılır. |
| `SCARED` | Önce kaçar, varınca 20 sn büzülür |
| `DRINKING` | Süte yürümeye başlayınca başlar; içme, durunca |

| Sahip | |
|---|---|
| `SLEEPING` | Yatağında uyur |
| `SEARCHING` | 4 sn kalkar, sonra arar. Saklanma yerine bakarken `peek`, yakalayınca `catch_player` çağrılır. |
| `CHASING` | Koşar |
| `RETURNING` | Yatağına yürür |

| Kazlar (`geese`) | |
|---|---|
| 0 `GUARD` | Gezer, otlar |
| 1 `ALERT` | Durup koşana bakar |
| 2 `CHASING` | Kovalar; saniyede bir `honk`, dibindeyse `peck` |
| 3 `HERDED` | Kısa oyuncudan kaçar |
| 4 `EATING` | Mısıra gider ve yer |
| 5 `PENNED` | Hepsi kümeste kilitli |

## Yeni canlı eklemek

`Creature`'ı genişlet; `setup` içinde görüntüyü ekle, `think(delta)` içinde karar ver, `on_noise` ile dinle. `travel`, `face`, `clear_line`, `path_length` hazırdır. Kedi ve sahip dışındakiler `ObstacleCreature`'dır. Ardından `Creatures.setup` içinde kendi etiketli noktasından (`marked`) doğur.

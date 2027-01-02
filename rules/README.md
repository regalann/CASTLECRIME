# rules: gün, para, üs, gürültü sayacı, şato geçişi, şato saati, kayıt

Oyun sahnesine üç düğüm konur, gerisi `EventBus` üzerinden yürür:

- `CastleLoader`: günün şatosunu ve üssü yükler. Her makinede çalışır. `hideout_scene` boşsa üs yoktur, lobide günün şatosu kurulur.
- `GameDirector`: oyunu yürütür. Yalnızca host'ta çalışır, istemcide susar. `castles` alanına yükleyici verilir. Yolu her makinede aynı olmalıdır, çünkü istemci "yükledim" haberini RPC ile gönderir.
- `NightEvents`: gecenin sürprizi. Her makinede kendi başına çalışır; `night_rolled` ile `heist_time_changed` ona yeter, ağdan başka haber geçmez.

| Dosya | İçindeki |
|---|---|
| `game_director.gd` | Sinyalleri dinler ve yayar |
| `castle_loader.gd` | Üssü ve günün şatosunu kurar |
| `run_state.gd` | Evreler, açık şatolar, hedef, toplam, zindan |
| `hideout.gd` | Üssün kasası, geliştirmeleri, geceye alınan aletler ([docs/us.md](../docs/us.md)); fiyatlar `core/hideout_catalog.gd` |
| `cards/` | Üsteki pişti ve batak: `CardTable` masayı ve ağı, `Pisti` ile `Batak` kuralları yürütür |
| `castle_clock.gd` | Çan, gelgit, rüzgâr, asker müziği ve horlamanın zamanı |
| `night_events.gd` | Gecenin sürprizini her makinede duyurur, ışıkları söndürüp yakar. Seçimi `core/night_rules.gd` yapar |
| `noise_meter.gd` | Gürültü sayacı |
| `save_store.gd` | `user://save.json` kaydı |
| `demo/rules_demo.tscn` | Düğmelerle deneme ekranı (F6) |
| `tests/` | Testler |

Test: `tests/run.sh rules`

## Diğer masalarla anlaşma

**Dinlediklerimiz**

| Sinyal | Kim yayar, nasıl |
|---|---|
| `phase_advance_requested` | `hud`: host'un başla/devam düğmesi; soygunda `etkilesim`: arabanın şoför kapısı. İstemciden gelirse yok sayılır. |
| `noise_made` | Şiddet boy çarpanı uygulanmış gelir. `VOICE` için şiddet "bir saniyelik konuşma"dır, kare süresine bölünmez; daha sık gelirse saniyenin en yükseği sayılır. Sayaca, sesin uyuyan sahibe yakınlığıyla (`NoiseRules.closeness`) ve o gece kaç kez uyandırıldığıyla (`NoiseRules.light_sleep`) çarpılıp eklenir. |
| `item_secured` | `etkilesim`: eşya arabaya konunca. Değer, kırılma payı düşülmüş son değerdir. Aynı `item_id` bir günde bir kez sayılır. |
| `owner_state_changed` | `yapayzeka`: sahip yatağına varınca `SLEEPING`. Sayaç o an sıfırlanır. Sayaç dolmadan alarma geçerse (üstüne eşya atıldı, gezerken hırsız gördü) sayacı doldurur ve uyarıyı gösteririz. Sayaç dolu değilken gelen `RETURNING` kendiliğinden gezintidir: yalnızca söylenir, sayaca dokunulmaz. |
| `player_caught`, `player_freed` | Zindana giren ve çıkan oyuncu. |
| `player_rejoined` | `ag`: zindandayken çıkıp dönen oyuncu zindanda kalır. |
| `hideout_upgrade_requested`, `hideout_tool_requested`, `hideout_castle_requested` | `etkilesim`: üsteki duraklar. Yalnızca `LOBBY`'de işler, olmayacak istek yok sayılır. |
| `hideout_tool_spent` | `etkilesim`: üsten getirilen alet soygunda kullanılınca. |
| `hideout_treasure_secured` | `etkilesim`: özel eşya arabaya konunca. Hedef tutarsa üssün olur. |
| `castle_cycle_hold_requested` | `yapayzeka`, `etkilesim`: `true` geldiği sürece engel kapalı kalır, `false` gelince dönemi baştan başlar. Müzik kutusunun kolu müziği böyle uzatır, uyanan ejderha horlamayı böyle keser. |

**Yaydıklarımız**

| Sinyal | Anlamı |
|---|---|
| `phase_changed` | `LOBBY` yeni günün başıdır: boylar, eşyalar, kedi, sahip ve zindan burada başa alınır. Şatoya bağlı işler bunu değil `castle_ready`'yi bekler, çünkü bu anda eski şato hâlâ sahnede olabilir. |
| `crew_size_changed` | Rafların yüksekliğini belirleyen kişi sayısı. Lobide iki yöne değişir, soygunda yalnızca düşer: ayrılan dönünce hedef eski hâline gelir ama raflar yükselmez. Yeni günde `phase_changed`'den önce gelir; sonradan katılana da önce bu anlatılmalı. |
| `hideout_changed` | Kasa, basamaklar, aletler, seçili ve açık olan son şato. Her evre değişiminden sonra da gelir. |
| `castle_ready` | Günün şatosu bu makinede kuruldu; üs kurulduysa gün `Castles.HIDEOUT`'tur. Oyuncular doğma yerine, kedi ve sahip yatağına şimdi konur. Ağdan geçmez, her makine kendisi yayar. |
| `loot_total_changed` | Bugünkü toplam ve hedef; her evre değişiminden sonra da gelir. |
| `heist_time_changed` | Kalan saniye, saniyede bir. |
| `castle_cycle_changed` | Dönemli engel açıldı veya kapandı. Etiketler: `clock_gong` (çalıyor), `tide` (su yüksek), `wind` (esiyor), `soldiers` (müzik sustu, kıpırdayan yakalanır), `dragon` (horluyor). Soygun başında hepsi kapalıdır ve bu ayrıca duyurulmaz. |
| `noise_mask_changed` | Çan veya horlama gürültüyü örtüyor. Açıkken sayaca hiçbir şey eklenmez. |
| `noise_meter_changed` | En çok saniyede 10 kez. `Tuning.METER_MAX` değeri bir kez gelir ve **sahibi uyandırma işaretidir**. |
| `owner_sleep_changed` | Uyandırılan sahip yatağına döndü; `wakings` o gece kaç kez uyandığıdır, uykusu o kadar hafiftir. Yeni gün 0'dan başlar, ayrıca duyurulmaz: dinleyen `phase_changed`'de sıfırlar. Daha önce soyulan şatoda soygun 1 ile başlar ve hemen duyurulur. |
| `owner_sleepless` | Sahip bu gece `Tuning.OWNER_SLEEPLESS_AT` kez uyandırıldı, bir daha yatmayacak. Daha önce soyulan şatoda da üç uyandırış ister. Yeni gün için `phase_changed`'de sıfırlanır. |
| `toast_requested` | `TOAST_OWNER_AWAKE`, `TOAST_OWNER_SLEEPLESS`, `TOAST_OWNER_STROLL`, `TOAST_OWNER_ASLEEP`, `TOAST_QUOTA_REACHED`, `TOAST_STILL_LOADING`. Başka masa bunları ayrıca yaymaz. |

## Akış

`LOBBY` → (`TRAVEL`) → `HEIST` → sonuç → `LOBBY`

`TRAVEL` yalnızca üs varken vardır: şato yolda kurulur, herkes kurunca soygun kendiliğinden başlar.

| Sonuç | Sonraki gün | Üs |
|---|---|---|
| Hedef tuttu: `RESULTS` | Daha geçilmemiş şato; kapısı kilitliyse eksik eşyanın şatosu | Hedefi aşan para kasaya girer |
| 10. gün hedef tuttu: `VICTORY` | 1. gün | Aynı |
| Hedef tutmadı: `GAME_OVER` | Aynı gün | Aletler gider, kasanın beşte biri kefalet olur |

Sonraki gün üsteki haritadan değiştirilebilir: açık olan her şato seçilir (`RunState.best_day`).

Hedef oyundaki kişi sayısına göredir ve soygun başlarken kesinleşir. Ayrılan olursa düşer, aynı sayıya dönülürse eski hâline gelir, yeni katılan artırmaz.

Herkes günün şatosunu yüklemeden soygun başlamaz; host erken basarsa `TOAST_STILL_LOADING` çıkar.

Soygun şu hâllerde biter: süre dolar, herkes zindana düşer, ya da hedef tutmuşken bir oyuncu arabanın şoför kapısından bitirir.

Ortak belgelerde olmayan varsayımlar [V]:

- Hedefi aşan para ertesi günün hedefine sayılmaz, üssün kasasına girer.
- Herkes yakalandığında hedef zaten tutmuşsa gün başarılı sayılır.
- Kayıt gün başınadır: soygun ortasında çıkan o güne baştan başlar. Tek kayıt vardır; menüdeki "Yeni oyun" onu siler.

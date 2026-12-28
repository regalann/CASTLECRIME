# rules: gün, para, gürültü sayacı, şato geçişi, kayıt

Oyun sahnesine iki düğüm konur, gerisi `EventBus` üzerinden yürür:

- `CastleLoader`: günün şatosunu yükler. Her makinede çalışır.
- `GameDirector`: oyunu yürütür. Yalnızca host'ta çalışır, istemcide susar. `castles` alanına yükleyici verilir. Yolu her makinede aynı olmalıdır, çünkü istemci "yükledim" haberini RPC ile gönderir.

| Dosya | İçindeki |
|---|---|
| `game_director.gd` | Sinyalleri dinler ve yayar |
| `castle_loader.gd` | Gün değişince şatoyu değiştirir |
| `run_state.gd` | Evreler, hedef, toplam, zindan |
| `noise_meter.gd` | Gürültü sayacı |
| `save_store.gd` | `user://save.json` kaydı |
| `demo/rules_demo.tscn` | Düğmelerle deneme ekranı (F6) |
| `tests/` | Testler |

Test: `tests/run.sh rules`

## Diğer masalarla anlaşma

**Dinlediklerimiz**

| Sinyal | Kim yayar, nasıl |
|---|---|
| `phase_advance_requested` | `hud`: host'un başla/devam düğmesi. İstemciden gelirse yok sayılır. |
| `noise_made` | Şiddet boy çarpanı uygulanmış gelir. `VOICE` için şiddet "bir saniyelik konuşma"dır, kare süresine bölünmez; daha sık gelirse saniyenin en yükseği sayılır. |
| `item_secured` | `etkilesim`: eşya arabaya konunca. Değer, kırılma payı düşülmüş son değerdir. Aynı `item_id` bir günde bir kez sayılır. |
| `owner_state_changed` | `yapayzeka`: sahip yatağına varınca `SLEEPING`. Sayaç o an sıfırlanır. |
| `player_caught`, `player_freed` | Zindana giren ve çıkan oyuncu. |

**Yaydıklarımız**

| Sinyal | Anlamı |
|---|---|
| `phase_changed` | `LOBBY` yeni günün başıdır: boylar, eşyalar, kedi, sahip ve zindan burada başa alınır. Şatoya bağlı işler bunu değil `castle_ready`'yi bekler, çünkü bu anda eski şato hâlâ sahnede olabilir. |
| `castle_ready` | Günün şatosu bu makinede kuruldu. Oyuncular doğma yerine, kedi ve sahip yatağına şimdi konur. Ağdan geçmez, her makine kendisi yayar. |
| `loot_total_changed` | Bugünkü toplam ve hedef; her evre değişiminden sonra da gelir. |
| `heist_time_changed` | Kalan saniye, saniyede bir. |
| `noise_meter_changed` | En çok saniyede 10 kez. `Tuning.METER_MAX` değeri bir kez gelir ve **sahibi uyandırma işaretidir**. |
| `toast_requested` | `TOAST_OWNER_AWAKE`, `TOAST_OWNER_ASLEEP`, `TOAST_QUOTA_REACHED`, `TOAST_STILL_LOADING`. Başka masa bunları ayrıca yaymaz. |

## Akış

`LOBBY` → `HEIST` → hedef tuttuysa `RESULTS` → ertesi gün `LOBBY`; tutmadıysa `GAME_OVER` → 1. gün `LOBBY`.

Herkes günün şatosunu yüklemeden soygun başlamaz; host erken basarsa `TOAST_STILL_LOADING` çıkar.

Soygun şu hâllerde biter: süre dolar, herkes zindana düşer, ya da hedef tutmuşken host bitirir.

Tasarım belgesinde olmayan varsayımlar [V]:

- Hedef tutunca host soygunu erken bitirebilir.
- Hedefi aşan para ertesi güne taşınmaz.
- Herkes yakalandığında hedef zaten tutmuşsa gün başarılı sayılır.
- Kayıt gün başınadır: soygun ortasında çıkan o güne baştan başlar.

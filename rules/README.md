# rules: gün, para, gürültü sayacı, kayıt

Oyun sahnesine bir `GameDirector` düğümü konur; gerisi `EventBus` üzerinden yürür. Yalnızca host'ta çalışır, istemcide susar.

| Dosya | İçindeki |
|---|---|
| `game_director.gd` | Sinyalleri dinler ve yayar |
| `run_state.gd` | Evreler, hedef, toplam, zindan |
| `noise_meter.gd` | Gürültü sayacı |
| `save_store.gd` | `user://save.json` kaydı |
| `demo/rules_demo.tscn` | Düğmelerle deneme ekranı (F6) |
| `tests/test_rules.tscn` | Testler |

Test: `godot --headless --path . --import`, sonra `godot --headless --path . res://rules/tests/test_rules.tscn`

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
| `phase_changed` | `LOBBY` yeni günün başıdır: boylar, eşyalar, kedi, sahip ve zindan burada başa alınır. |
| `loot_total_changed` | Bugünkü toplam ve hedef; her evre değişiminden sonra da gelir. |
| `heist_time_changed` | Kalan saniye, saniyede bir. |
| `noise_meter_changed` | En çok saniyede 10 kez. `Tuning.METER_MAX` değeri bir kez gelir ve **sahibi uyandırma işaretidir**. |
| `toast_requested` | `TOAST_OWNER_AWAKE`, `TOAST_OWNER_ASLEEP`, `TOAST_QUOTA_REACHED`. Başka masa bunları ayrıca yaymaz. |

## Akış

`LOBBY` → `HEIST` → hedef tuttuysa `RESULTS` → ertesi gün `LOBBY`; tutmadıysa `GAME_OVER` → 1. gün `LOBBY`.

Soygun şu hâllerde biter: süre dolar, herkes zindana düşer, ya da hedef tutmuşken host bitirir.

Tasarım belgesinde olmayan varsayımlar [V]:

- Hedef tutunca host soygunu erken bitirebilir.
- Hedefi aşan para ertesi güne taşınmaz.
- Herkes yakalandığında hedef zaten tutmuşsa gün başarılı sayılır.
- Kayıt gün başınadır: soygun ortasında çıkan o güne baştan başlar.

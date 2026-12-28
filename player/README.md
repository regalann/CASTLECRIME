# player/: oyuncu gövdesi ve eşya fiziği

Deneme odası: `player/demo/player_demo.tscn` (WASD, Shift, Ctrl, Boşluk; arkadaşının yanında Q boy verir, E ondan alır).
Test: `tests/run.sh test_player`

## PlayerBody (`player.tscn`)

Başlangıç noktası ayakların altıdır. Her gövde `players` grubundadır. `Placeholder` geçici görüntüdür, modelle değişir.

| Kim | Ne yapar |
|---|---|
| gameplay | Her fizik karesinde `move_input` (y geri), `wants_run`, `wants_crouch`, `wants_jump` ve `rotation.y` yazar. Kamera için `eye_height()`, erişim için `reach()` okur. |
| ağ | `peer_id` ve düğümün yetkisini verir. Konum, `rotation.y` ve `gait` eşitlenir; başka alan gerekmez. Boy `EventBus.height_changed` ile gelir. Host hızı `MovementRules.top_speed` ile denetler. İstemcide `push_requested` sinyalini host'a iletir, host eşyaya `apply_impulse` uygular. |
| etkileşim | Saklanınca `movement_enabled = false`, büyük eşyada `carried_mass` (kg), doğma ve zindan için `teleport()`. Host, başka oyuncunun yerde olup olmadığını `is_grounded()` ile sorar; `is_on_floor()` uzaktaki kopyada hep false döner. |
| animasyon, ses | `stepped(gait, loudness)`, `gait`, `body_height`, `velocity`, `is_grounded()`; hepsi uzaktaki kopyada da doğrudur. |

- Adım sesi (`noise_made`, STEP) her makinede, uzaktaki kopyalar dahil, yer değişiminden hesaplanır. **Ağ katmanı STEP gürültüsünü yeniden yaymamalı**, yoksa iki kez sayılır. Konum saniyede 20 kez gelse de adım sayısı değişmez.
- Gövde boyu kendisi değiştirmez; yalnızca `EventBus.height_changed` ile gelen değeri uygular. Boy oyuncular arasında geçer, kimse tek başına uzayıp kısalamaz. `reset_height()` yalnızca gün başı içindir.
- Alçak tavan altında uzayan oyuncu sığdığı kadar uzar, eğilmiş sayılır ve çömelme hızında yürür. Tavan bitince doğrulur.
- Dar aralıkta uzayan oyuncu genişlemez; aralıktan çıkınca yavaşça genişler.

## LootBody (`loot_body.gd`)

`RigidBody3D`; altına bir `CollisionShape3D` ve model eklenir, `mass` verilir. Çarpınca `impacted(speed)` ve ITEM gürültüsü yayar. Bırakmak veya fırlatmak için `release(konum, hız)`. Yalnızca host'ta serbesttir, istemcide `freeze = true` olur ve itilince yerinden oynamaz, `push_requested` ile host'tan istenir; ITEM gürültüsünü istemcilere ağ katmanı taşır.

## Seviye için ölçüler

| | |
|---|---|
| Çarpışma katmanları | 1 dünya, 2 oyuncu, 3 eşya |
| Gövde çapı | 1,00 m boyda 44 cm, 1,85 m boyda 60 cm, 2,70 m boyda 76 cm |
| Basamak | en çok 30 cm yükseklik; test edilen 20 cm yükseklik, 30 cm derinlik |
| Rampa | en çok 45 derece; test edilen 25 derece, şato merdiveninde denenen 33 derece |
| Çömelince yükseklik | boyun %60'ı |
| Zıplama | kısa 45 cm, normal 40 cm, uzun 20 cm |

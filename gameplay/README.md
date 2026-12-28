# gameplay: kontroller, kamera, boy aktarımı, denge

| Dosya | İçindeki |
|---|---|
| `player_rig.tscn` | Yerel oyuncunun kamerası, girdisi ve boy verme isteği. Yalnızca bu makinedeki oyuncunun gövdesine eklenir. |
| `height_transfer.gd` | Boy defteri. Oyun sahnesine bir tane konur, yalnızca host'ta çalışır. |
| `transfer_rules.gd`, `look_rules.gd` | Mesafe, nişan ve dönüş hesapları |
| `controls.gd` | Tuş düzeni ve oyuncu ayarları (hassasiyet, ters eksen, çömelme/koşma aç-kapa, baş sallanması) |
| `demo/gameplay_demo.tscn` | Tek kişilik deneme odası (F6). Tab ile oyuncular arasında geçilir. |

Test: `tests/run.sh gameplay`

## Tuşlar

| Eylem | Klavye ve fare | Kol |
|---|---|---|
| Yürü | WASD | Sol çubuk |
| Bak | Fare | Sağ çubuk |
| Koş | Shift | Sol çubuğa bas |
| Çömel | Ctrl | B |
| Zıpla | Boşluk | A |
| Boy ver (basılı tut) | Sağ tık | LT |
| Etkileşim | E | X |
| Eşyayı kullan | Sol tık | RT |
| Eşyayı bırak | G | Y |
| Envanter | 1, 2, 3 | Yön tuşları |
| Bas-konuş | V | LB |
| Menü | Esc | Start |

Tuş adları `Controls` sabitleridir. İlk kullanan `Controls.ensure_actions()` çağırır. Harfler fiziksel konumdur, Q ve F klavyede aynı yerdedir.

## Diğer masalarla anlaşma

- **ag:** `height_give_requested` istemciden host'a gider; host `giver_id` gönderenle aynı mı bakar ve sinyali kendinde yeniden yayar. `height_changed`, `height_flow_started`, `height_flow_stopped` host'tan herkese gider. Akış sürerken `height_changed` saniyede en çok 20 kez gelir. Sonradan katılana bütün boylar bir kez gönderilir. Kopup dönen oyuncuya eski `peer_id` değeri verilmeli; yeni kimlikle 1,85 m'den başlar ve çıkıp girerek boyunu değiştirmiş olur.
- **fizik:** gövde `players` grubundadır; `peer_id`, `height`, `body_height`, `eye_height()` verir, `move_input`, `wants_run`, `wants_crouch`, `wants_jump` alır. `rotation.y` bu klasörden yazılır.
- **etkilesim:** eşya almak için oyuncu yerde olmalı (`is_on_floor()`). Yoksa zıplamak, boy istemenin yerini tutar.
- **hud:** `height_target_changed` boy verme ipucunu açıp kapatır; `height_flow_stopped` nedeni söyler. Menü açılınca `PlayerRig.controls_enabled = false`.

**Kural [E]:** kimse kendi kendine uzayıp kısalamaz; boy yalnızca bir oyuncu diğerine verince değişir.

## Varsayımlar [V]

- Oyundan çıkanın boyu kimseye dağıtılmaz. Aynı gün aynı `peer_id` ile dönerse kaldığı boydan sürer.
- İki kişi birbirine aynı anda boy veremez, ama birkaç kişi aynı kişiye verebilir.
- Saklanan oyuncu boy alıp veremez.
- Boylar `LOBBY` evresinde, yani yeni günün başında sıfırlanır.

## Gürültü dengesi

`VOICE_NORMAL` 1, `VOICE_SHOUT` 9 ve `METER_DECAY` 4. Aralıksız: beş yürüyen uyandırmaz; durup konuşan beş kişi 100 sn; beş yürüyen ve bir konuşan 100 sn; beşi yürüyüp konuşursa 20 sn; beş koşan 7 sn; tek bağıran 20 sn. Kaba bir benzetimde dikkatli ekip sahibi hiç, sıradan ekip on soygunun dördünde, gürültülü ekip her soygunda uyandırdı. Gerçek oyuncularla denenmedi.

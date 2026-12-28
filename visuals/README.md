# visuals/: ışık, gökyüzü, hava ve efektler

`visuals.tscn` ana sahneye bir kez eklenir; gerisini `EventBus` ile kendisi yapar. Menüde de çalışır: gece göğü görünür. Sahnede başka `WorldEnvironment` veya yönlü ışık olmamalıdır.

Denemek için `demo/visuals_demo.tscn` sahnesini aç (F6): 1-0 on şatonun havası, Q kalite, T boy aktarımı, G gürültü, K kedi, O sahip, P para.
Test: `tests/run.sh visuals`

| Dosya | İçindeki |
|---|---|
| `castle_themes.gd` | On şatonun renkleri, ışığı, havası. Bir şatonun görünümünü değiştirmek için burayı düzenle |
| `castle_theme.gd` | Bir temanın alanları ve varsayılanları |
| `castle_atmosphere.gd` | Şato kurulunca gökyüzü, ay, sis, alevler, hava ve malzemeyi kurar |
| `lights/` | Alev ve titreyen ışıklar |
| `ambience/` | Yağmur, kar, sis, kor; havada süzülen toz, tüy, konfeti |
| `materials/` | Duvar ve zemin modellerinin temaya göre boyanması |
| `effects/` | Boy hortumu, gürültü halkası, canlıların baş üstü işaretleri, eşya parıltısı, para |

## Kalite

`Atmosphere.quality` ayar ekranından yazılır. Işık sayısı değişmez, yalnızca pahalı işler kapanır.

| | Gölge düşüren alev | Parlama ve köşe gölgesi | Hacimli sis |
|---|---|---|---|
| `LOW` | 1 | yok | yok |
| `MEDIUM` (varsayılan) | 5 | var | yok |
| `HIGH` | 9 | var | var |

## Diğer masalarla anlaşma

- **seviye:** `level_light` grubundaki noktalara alev ve ışık konur. `tag`: `torch`, `chandelier`, `fireplace`, `candle`, `lantern`; konum alevin yeri, +Z odaya bakan yön. Hiç nokta yoksa her odaya bir avize ışığı konur. `assets/structure/` modelleri boyanır, mobilya kendi renginde kalır. Hava yalnızca `open_sky` odalara yağar.
- **yapayzeka:** kedi `cats` grubunda ve `cat_id` alanlı, sahip `castle_owner` grubunda olunca işaretler kendiliğinden gelir. İsteğe bağlı `sign_height` işaretin yüksekliğidir. Başka canlıya `MoodSign` eklenip `mood` yazılır.
- **etkilesim:** `loot_items` grubundaki gövdeler uzaktan parıldar; gizlenen eşya susar.
- **Sahip uyanınca** bütün alevler parlar ve kızıllaşır (`owner_state_changed`), dönüp yatınca sakinleşir.

## Varsayımlar [V]

- Ay her şatoda güneydoğudadır; avluyu, güney ve doğu pencerelerini aydınlatır.
- Gürültü halkası duyulma mesafesini bire bir göstermez, yalnızca şiddeti anlatır.
- Yalnızca dinleyen, karar vermeyen kod: ağdan hiçbir şey geçmez.

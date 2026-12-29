# visuals/: ışık, gökyüzü, hava ve efektler

`visuals.tscn` ana sahneye bir kez eklenir; gerisini `EventBus` ile kendisi yapar. Menüde de çalışır: gece göğü görünür. Sahnede başka `WorldEnvironment` veya yönlü ışık olmamalıdır.

Denemek için `demo/visuals_demo.tscn` sahnesini aç (F6): 1-0 on şatonun havası, Q kalite, T boy aktarımı, G gürültü, K kedi, O sahip, C dönemli engel (su, rüzgâr, çan, horultu), P avludaki kamyonete ganimet, N kalan süre (gün ağarması), H saklanma görüntüsü.
Test: `tests/run.sh visuals`

| Dosya | İçindeki |
|---|---|
| `castle_themes.gd` | On şatonun renkleri, ışığı, havası. Bir şatonun görünümünü değiştirmek için burayı düzenle |
| `castle_theme.gd` | Bir temanın alanları ve varsayılanları |
| `castle_atmosphere.gd` | Şato kurulunca alevleri, havayı, süsleri ve malzemeyi kurar; kaliteyi ayarlar |
| `sky/` | Gökyüzü, ay ışığı ve sis (`castle_air.gd`): temanın rengine günün ağarması, evin telaşı ve suyun altı biner |
| `lights/` | Alev ve titreyen ışıklar |
| `castle_walls.gd` | Plandaki duvarların yüzleri ve ışığın önünün açık olup olmadığı |
| `castle_ledges.gd` | Boşluğun üstünde duran üst kat duvarlarının altındaki taş kiriş; duvar modellerinin altı açıktır |
| `stair_backs.gd` | Merdivenlerin modelde düz levha olan arkasına giydirilen duvar |
| `skyline/` | Şatonun göğe çizilen yüzü: mazgallar, külahlı kuleler, ışığı yanan pencereler, tüten bacalar, tepedeki flamalar |
| `ambience/` | Yağmur, kar, deniz sisi, kor; havada süzülen toz, tüy, konfeti; duvarların dışındaki orman ve deniz; pencerelerden süzülen ay ışığı; duvar flamaları ve saçaklardan sarkan buz; armalı halılar; duvar dibine dökülenler, tavan köşelerindeki örümcek ağları, kirişlerden sarkanlar (küçük süslerin mesh'ini `low_poly.gd` çizer); zindanın tebeşir karalamaları; duvar dibindeki fare evi; hazine odasının altını ve kadifesi (`treasury.gd`); ekibin "aranıyor" afişleri (`wanted_posters.gd`); avlunun patikası, otu ve çiçeği; gecenin canlıları (`night_life.gd`): kulenin çevresinde uçanlar, ateş böcekleri, pervaneler, pencereden ve çalıdan bakan hayvanlar |
| `pieces/` | Modellere can veren kod: dönen dişliler, sarkaç, kule saati, kazan, şamdan, altın yığını; kamyonetin yaylanan gövdesi (`van_body.gd`), içindeki ganimet yığını (`van_haul.gd`) ve ışıkları; konuşan kapının arkasındaki tahtalar ve karikatürü |
| `zones/` | Alanı veya zamanı olan engeller: su baskını, yer sisi, rüzgâr, altın zemin (serpili paralarla), çan ve horultu halkaları |
| `materials/` | Duvar ve zemin modellerinin temaya göre boyanması, koltuk ve yatak örtülerinin rengi (temadaki `fabric`), hazır kilimlerin örgüsü, flama kumaşı, yerdeki altın kakma, afiş kâğıdı ve on şatonun arması (`emblems/`) |
| `finale/` | Gecenin başındaki ve sonundaki kısa sahneler: şatoya varış (`arrival.gd`), kaçış ve zafer (`getaway.gd`), zindan (`dungeon.gd`). Şatodan ayrı bir dünyada çizilirler (`finale.gd`) |
| `effects/` | Boy hortumu, gürültü halkası, canlıların baş üstü işaretleri, eşya parıltısı, para; ejderhanın alevi, hayaletin ışıltısı, su sıçraması, uçuşan kırıklar, nefes, öksürük, notalar ve konuşanın yanaklarındaki çizgiler (`voice_lines.gd`); çalınan eşyanın yerinde kalan iz ve kart (`stolen_spot.gd`); sersemleyenin başında dönen yıldızlar ve kendi ekranında çift görme (`dizzy_view.gd`), uyuyanın burnundaki balon (`sleep_bubble.gd`), itilenin hız çizgileri, fırlatılanın izi, kovalayan sahibin tozu (`chase_dust.gd`), kirli ve ıslak ayak izleri, konfeti; yakındaki gümbürtüyle sarsılan ekran (`camera_shake.gd`); hırsızın gövdesiz başı (`thief_head.gd`), saklanan arkadaşın dışarı bakışı (`peeking_head.gd`), kimin başına ne ödül konduğu (`bounties.gd`), saklananın kendi ekranında saklandığı yerin içi (`peek_view.gd`), yakalananın ekranında çuvalın içi (`sack_view.gd`) |

## Kalite

Kalite ekran kartına göre kendisi seçilir (tümleşik kartta düşük), oyun 40 karenin altına inerse bir kademe düşer. Ayar ekranı `castle_atmosphere` grubundaki düğümde `choose_quality(kalite)` çağırınca seçim oyuncuya geçer. Işık sayısı değişmez; gölgeler, kenar yumuşatma, parlama ve düşükte 3B çözünürlük değişir. Dolu duvarların arkasındaki odalar hiç çizilmez (`castle_occluders.gd`).

| | Gölge düşüren alev | Parlama ve köşe gölgesi | Kenar yumuşatma | Hacimli sis |
|---|---|---|---|---|
| `LOW` | 1 | yok | yok | yok |
| `MEDIUM` (varsayılan) | 5 | var | 2x | yok |
| `HIGH` | 9 | var | 4x | var |

Bir efektin mesh'i, boyası ve hareketi bir kez kurulup elde tutulur (`Particles.keep`), oyun açılırken hepsi bir kez menünün arkasında oynar (`effects/rehearsal.gd`). İlk çizilişte derlenen gölgelendirici oyunu böylece soygunun ortasında takmaz. Yeni bir efekt eklersen provaya da ekle.

## Diğer masalarla anlaşma

- **seviye:** `level_light` grubundaki noktalara alev ve ışık konur. `tag`: `torch`, `chandelier`, `fireplace`, `candle`, `lantern`; konum alevin yeri, +Z odaya bakan yön. Hiç nokta yoksa her odaya bir avize ışığı konur. `assets/structure/` modelleri boyanır, mobilya kendi renginde kalır. Hava yalnızca `open_sky` odalara yağar.
- **Flamalar ve buz** burada asılır, plana konmaz: flama her odada boş duvarlara birer atlayarak, buz yalnızca kar yağan şatoda. Önünde mobilya, raf, tablo, kol veya merdiven olan duvar boş kalır. Rengi, modeli ve arması temadadır. Koridor sonu gibi çıkmaz odalar ve mahzenler flama almaz.
- **Halılar** da burada serilir, plana konmaz: ahşap zeminli odaların ortasına armalı halı, uzun oda ve koridorlara yolluk (`floor_rugs.gd`). Merdivenin, ağır mobilyanın, saklanma yerinin, gıcırdayan veya altınlı zeminin üstüne serilmez; mutfak ve atölye çıplak kalır, hazine odasında yerine altın kakma vardır. Rengi temadaki `rug`, boşsa flamanınkidir. Ses ve gürültü için zemin yine ahşaptır.
- **Dökülenler ve örümcek ağları** da burada konur, plana konmaz: duvar diplerine kılçık, tüy, sayfa, denizyıldızı, kemik gibi küçük şeyler (`litter`), tavan köşelerine ağ (`webs`, köşelerin ne kadarında olduğu). Üstlerine basılır, ses çıkarmazlar, toplanmazlar; kapı ağzı, merdiven, mobilyanın altı ve halı boş kalır. Beş ağdan birinde örümcek sarkar, 4 m yaklaşınca yukarı kaçar.
- **Kirişlerden sarkanlar** (`ceiling_hangings.gd`): sarımsak, kurutulan balık, zincir, buz, oyuncak yıldız... Türü temadaki `hanging`. Alt uçları zeminden 2,3 m'den yüksektedir; mobilyanın, rafın, avizenin, kolun, kapının ve merdivenin çevresi boş kalır. Çarpışmaları yoktur, başı değen dev onları yana iter.
- **Hazine odaları** (`treasury.gd`): `treasury` ve `vault` odalarının zeminine şatonun armasını taşıyan altın kakma, duvarlarının tepesine saçaklı kadife, iki kat yüksekse tavanına mumlu dev taç, kapılarının dışına altın taç konur. Yerlerini plandan bulurlar, çarpışmaları yoktur, kapının açıklığına inmezler. Buraya döküntü, örümcek ağı, kirişten sarkan ve fare evi konmaz.
- **"Aranıyor" afişleri** (`wanted_posters.gd`): arabadan inince görülen duvarda ve nöbetçi odasında oyundaki herkese bir afiş; üstünde kendi yüzü, şapkası, adı ve ödülü. Ödül, kamyonete attıklarının değeriyle büyür (`bounties.gd`); bir sonraki şatoda yeni hâliyle basılır, yeni oyunda sıfırlanır. Yazıları `ui/lang/` içindeki `POSTER_WANTED` ve `POSTER_REWARD`. Ekip, ad, ödül veya dil değişince yüzler bir kare çizilip resme dönüşür (`wanted_sheet.gd`), sonrasında kâğıtlar düz resimdir.
- **Zindandaki karalamalar** (`cell_doodles.gd`): hücrenin dolu duvarlarında tebeşir çizimleri; ilki şatonun üstü çizilmiş armasıdır. Yeni çizim için beyaz çizgili bir SVG'yi `ambience/doodles/` içine koyup `DRAWINGS`'e ekle. Taşların üstüne `Decal` olarak düşerler.
- **Fare evi** (`mouse_house.gd`) her şatoda bir tanedir, plana konmaz: engelsiz bir odada, kapıdan uzak, önü boş bir duvarın süpürgeliğine oyulur. Fare 0,95 m'den kısa hırsıza çıkıp el sallar; iri biri veya uyanık kedi yaklaşınca kapısını çarpıp ışığını söndürür. Çarpışması ve sesi yoktur.
- **Kuleler ve mazgallar** plandan çıkar (`castle_skyline.gd`), çarpışmaları yoktur, en üst katın tavanından yukarıda dururlar. Baca, şöminenin veya ocağın üstündeki çatıdadır. Sahip uyanınca kulelerin sönük pencereleri de yanar: avluda bekleyen bunu görür.
- **Avlunun yeri:** her kapıdan kamyonetin yükleme alanına patika çizilir, alçak geçidinki dardır; duvar diplerinde ot, öbek öbek çiçek biter (`yard_meadow.gd`). Yürüyenin ayağının altında yatarlar, kimseyi gizlemezler. Çiçeğin türü ve rengi temadadır (`bloom`, `petals`).
- **Gece canlıları** engel değildir, çarpışmaları ve sesleri yoktur. Kulenin çevresinde uçan (`flyer`), ateş böceği (`fireflies`) ve bakan hayvanın gözü ile kulağı (`eyes`, `ears`) temadadır. Bakanlar 4-5 m yaklaşınca aşağı siner.
- **Canlanan modeller** dosya adından tanınır, plana koymak yeter: `gear_*`, `clockwork_box`, `pendulum_great`, `ship_wheel`, `clock_face_large`, `cauldron`, `alembic`, `cooking_pot`, `kitchen_stove`, `toy_train`, `candelabra_floor`, `gold_pile_*`, `getaway_van`. Birbirine değen dişliler kendiliğinden ters yöne döner. Yer şamdanı ışığını kendi getirir, ayrıca `candle` noktası istemez.
- **Kule saati** soygunun kalan süresini gösterir (`heist_time_changed`): süre bitince akrep ve yelkovan 12'dedir.
- **Gün ağarması:** aynı sinyalle, soygunun son 150 saniyesinde ayın altındaki ufuktan gün ağarır, ay ışığı ve pencere huzmeleri ısınır. Yeni günün şatosu yine geceyle başlar.
- **Saklanan oyuncu** yalnızca kendi ekranında sandığın ağzını, yatağın altını, dolabı veya perdeyi görür (`hide_entered`, `hide_exited`). Tür, saklanma noktasının `tag` alanından gelir; yeni bir tür için `PeekView.PLACES` ve shader'a ekle.
- **Saklanan arkadaş** dışarıdan başından tanınır, çünkü `interact/` sandıkta ve perdede gövdesini çizmez (`HideSpot.STYLES` içindeki `seen`). Sandıkta gözleri kapağın aralığından bakar, kapağı aralayınca (`AJAR`) başı çıkar, nefesini tutunca (`HOLDING`) eğilir. Perdede başı iki kanadın arasından uzanır, nefesini tutunca ve uyanık sahip 6 m yaklaşınca içeri çekilir. Baş uyanık sahibe, o yoksa yanına gelen arkadaşına döner; kimse kendi başını görmez. Kimi ele vereceğine bakan kod buna bakmaz.
- **Kaçış kamyoneti:** gün başında arka kapıları açılır. `item_secured` gelince eşya, son taşıyanın elinden (`item_picked_up`) veya düştüğü yerden kasaya uçar, değeri kadar para fışkırtıp yığına oturur, kamyonet yaylanır. Tablolar kasanın duvarlarına asılır, 1,25 m'den uzunlar tavana çıkıp iple bağlanır, kocaman kalkan yanına takılır. Modelin adı `van_door_left` ve `van_door_right` olan kapıları döner. Görünen, modelin kopyasıdır; çarpışan asıl model kapıları kapalı durur, kimse kasaya giremez. Kasasındaki lamba hep yanar; günün hedefi dolunca (`loot_total_changed`) konfeti fışkırır, farları yanar, motoru titrer, egzozu tüter.
- **Şatoya varış** (`finale/arrival.gd`): bir şatoya ilk gelişte, soygun başlarken 5,5 saniyelik film oynar. Kamyonet farlarını söndürüp süzülür, tepedekiler "şşş" der; sonra şatonun nöbetçisi ve uyuyan sahibi görünür, perde sahibin yüzünde kapanıp oyuncunun gözünde açılır. İçerisi kopya değil, birazdan girilecek şatonun kendisidir: ikinci bir kamera ona `CastleShot`ın bulduğu yerden bakar. Nöbetçiyi, uzaklığı ve açıyı oradaki `GUARDS` tablosu söyler; yeni şatoya bir satır eklenir. Soygunun süresi işler, kontroller açıktır. Basılan her tuş (konuşma tuşu dışında) filmi geçer ve oyuna da gider. Ev sahibi uyanınca, kedi kovalayınca, oyuncu sersemleyince, itilince veya yakalanınca film kendiliğinden kesilir. Aynı şatoya yeniden gelene ve yarıda katılana gösterilmez. Düğüm film bitince gizlenir; arayüz göstergeleri o zaman açar.
- **Soygunun sonu** (`finale/`): `phase_changed` ile `RESULTS` gelince ekip kamyonetle avlunun duvarını delip kaçar, `GAME_OVER` gelince hücrede sıraya dizilir, `VICTORY` gelince gün doğarken on şatonun sahibi birden kovalar. Kamyonete 7 m'den uzakta kalan veya hücrede olan kamyonetin arkasından koşar, 3,2 m'den uzun olan yanından. Kasada o gün çalınanlar durur. Her makine kendi sahnesini oynatır; şato o sırada çizilmez. Arayüz `finale` grubundaki düğüme bakar: sahne varken `visible` açıktır, film bitene kadar `seconds_left()` sıfırdan büyüktür, `skip()` filmin sonuna atlar. Film bitince sahne sonuç ekranının arkasında sürer. Anların sesi `Finale.SOUNDS` içindedir.
- **Kaçış yolu** (`getaway_road.gd`): yolun kenarına dizilen eşyalar şato başına `ROADSIDE` içindedir; denizdeki şatodan iskeleyle çıkılır (`getaway_pier.gd`). Duvardaki deliğin biçimi kamyonetle tepesindekilerin boyundan çıkar (`broken_wall.gd`). Hücrenin önündeki nöbetçi `Dungeon.GUARDS` içindedir.
- **Ayak izleri:** temada `dirt` varsa (kar, çamur, is) avludan içeri girenin ilk 18 adımı iz bırakır, sudan çıkanınki her şatoda ıslaktır. Görüntünün `foot_down` sinyalinden ve gövdenin `height` alanından gelir: cücenin izi minik, devinki kocadır. İz 50 saniyede silinir; otun, merdivenin ve eşyanın üstünde kalmaz.
- **yapayzeka:** kedi `cats` grubunda ve `cat_id` alanlı, sahip `castle_owner` grubunda olunca işaretler kendiliğinden gelir. İsteğe bağlı `sign_height` işaretin yüksekliğidir. Öteki canlılar `obstacles` grubunda; hangi durumda hangi işaretin çıktığı `effects/obstacle_moods.gd` içindedir.
- **Sersemleyen sahip:** `owner_dazed(seconds)` gelince başında o kadar süre yıldızlar ve civcivler döner, soru işareti saklanır. Ayağa kalkınca kulaklarından buhar tüter (`owner_rage.gd`): her sersemleyişten sonra daha sık, beşincide başı alev alır. `owner_state_changed(SLEEPING)` gelince yatışır.
- **Kovalayan sahip** 3 m/sn'den hızlı koşarken ardında toz bırakır, hızlandıkça koyulaşır (`chase_dust.gd`). Hızı her makine sahibin yerinden ölçer.
- **Ekran sarsıntısı** kameranın yalnızca `h_offset` ve `v_offset` alanlarını oynatır, yerine ve dönüşüne dokunmaz. Yeni bir gümbürtü için `camera_shake` grubunda `at(nokta, boy, uzaklık)` çağır. Ayarlardan baş sallanmasını kapatanın ekranı sarsılmaz.
- **Arkadaşa şaka:** `player_stunned(peer_id, by_peer_id, seconds)` gelince oyuncunun başında süre boyunca yıldızlar döner; kendi ekranında yıldız yerine çift görür ve bir kez sarsılır. `player_shoved(peer_id, by_peer_id, velocity)` gelince arkasında hız çizgileri, uzağa savrulursa duman izi kalır. İkisinde de şakayı yapanın başından "HA HA" yükselir. Bakışın yana yatması `gameplay/`, gövdenin sendelemesi `animation/` içindedir.
- **Horlama balonu:** sahip ve kedi `SLEEPING` olunca burunlarında `sleep` hareketinin nefesiyle şişip iner. Sahibinki `noise_meter_changed` arttıkça büyür, titrer ve kızarır; uyanınca patlar.
- **Yakalanma:** `player_caught(peer_id)` gelince yakalananın ekranı o karede donar, kafasına ganimet çuvalı iner, 1,6 saniye sonra kalktığında zindandadır (`sack_view.gd`). Ötekiler sahibin ellerinde, bacakları tepinen ve kendi şapkasını taşıyan çuvalı görür (`bagged_thief.gd`); gerçek gövde o sırada zindandadır. Süreleri `HumanClips.catch` hareketine göredir.
- **Zorlanan kapak:** `hide_state_changed` içinde `PUSHING` varken kapağın iki yanından her vuruşta toz ve çizgiler çıkar, `SLAMMED` gelince kıymıklar uçar (`lid_effects.gd`). Kapaklı yeni bir saklanma yeri için `LidEffects.LIDS`'e ekle.
- **Ejderha ve hayalet** görüntülerini `obstacle_state_changed` ilk geldiğinde bir kez takınır. Ejderhanın dumanı ve alevi `animation/creatures/dragon_clips.gd` içindeki nefes ve kükreme anlarına bağlıdır, süreler `effects/dragon_breath.gd` başındadır; `state` alanından okunur. Hayaletin gövdesi modeldeki `ghost` adlı boyadan tanınır.
- **Ağızdan çıkanlar:** `humming_changed` notaları açıp kapar. Notanın rengi `ObstacleRules` sınırlarını izler: ince ses sarı, kalın ses mavi, arası beyaz; boy değişince renk de değişir. Oyuncunun kimliğiyle gelen `OBSTACLE` gürültüsü öksürüktür. Nefes yalnızca temasında `cold` olan şatoda görünür, saklananınki görünmez.
- **Konuşanın çizgileri:** `talking_changed(peer_id, talking)` gelince konuşan arkadaşın iki yanağından heceler gibi açılıp kapanan çizgiler çıkar, rengi notalarla aynıdır. Kendi ağzından çıkanı kimse görmez.
- **Çalınanın yeri:** bir eşya ilk kez alınınca (`item_picked_up`) noktasına iz kalır: rafta ve yerde tozun ortasında temiz bir leke, duvarda çerçevenin ardındaki solmamış yer, bir de alanın renginde, dil çıkaran bir kart. Duvara asılan yeni bir eşyayı `StolenSpot.WALLED`'a ekle; test unutulanı söyler.
- **Kırılanlar:** `item_broken` gelince eşyanın durduğu yerden, `obstacle_state_changed(id, &"glass", 2)` gelince vitrinin camından parçalar uçar. Eşyanın renkleri `effects/breakage.gd` içindedir, yazılmayan eşya mermer beyazı kırılır.
- **etkilesim:** `loot_items` grubundaki gövdeler uzaktan parıldar; gizlenen eşya susar. Bakanın gözünden 2 m'den yukarıda duran eşya sürekli bir hale taşır; hale eşyanın o anki yerine bağlıdır, raf taşınınca onunla gider.
- **Yüksek odalar ve boy:** iki kat yüksek odaların (5 m ve üstü) tavanına yakın, gölgesiz dolgu ışığı konur; yeri `Room.height` ile hesaplanır. Boy hortumu ve ok halkası `body_height` ile ölçeklenir (0,5 m cüceden 7 m deve). Hava 14 m'den yağar.
- **Konuşan kapı:** `voice_door_leaf` adlı kanadın yüzü olmayan yanına tahtalar, demir kuşaklar ve tebeşir karikatürü takılır (`voice_door_back.gd`), kanatla birlikte açılır.
- **Kapı kanatları** duvardaki boşluğu dolduracak kadar, her yandan 5 cm büyütülür (`door_leaf.gd`): yandan bakınca aralıktan arka oda görünürdü. `Door` sınıfına ve çarpışma kutusuna dokunulmaz.
- **Kırpışma:** aynı düzlemde üst üste binen iki yüzey yürürken titrer. Duvarların ahşabı ve koyu taşı ekran kartına birkaç milimetre uzak gösterilir (`castle_stone.gdshader`), merdiven arkası üst döşemeden 8 cm alçak kalır. Yeni modelde üst üste binen parçalar arasında en az 5 mm bırakılır.
- **Kollu avizeler:** bir `SWITCH` noktasının `settings.light` ile gösterdiği ışık burada yakılmaz, `interact/` açar.
- **Engeller:** `level_hazard` noktalarının `tag` ve `zone` alanı okunur: `tide`, `wind` (+Z esme yönü), `fog`, `gold_floor`, `clock_gong`, `dragon`. Su ve sisin yüksekliği `CastleTuning.TIDE_DEPTH` ve `FOG_TOP`'tur. Dönemler `castle_cycle_changed` ile gelir. Sis `obstacle_state_changed(id, &"fog", 1)` gelince dağılır, `0` gelince geri dolar.
- **Sahip uyanınca** bütün alevler parlar ve kızıllaşır (`owner_state_changed`), dönüp yatınca sakinleşir.

## Varsayımlar [V]

- Ay her şatoda güneydoğudadır; avluyu, güney ve doğu pencerelerini aydınlatır. Tavanları aydınlatmaz: gölgesinin payı kirişlere sızardı. Payı (`shadow_bias`) 0,06'yı geçerse tavanın hemen altına ışık sızar, 0,04'ün altında eğik çatılar beneklenir.
- Dönen parçalar ve meşale kolları gölge düşürmez.
- Su 4 saniyede kabarır ve çekilir; sis 2,5 saniyede dağılır.
- Gün ağarması yalnızca görüntüdür: şatoyu az aydınlatır, kimsenin görmesini kolaylaştırıp zorlaştırmaz.
- Saklanma görüntüsü ekranın ortasını hep açık bırakır.
- Suda atılan adımın ve suya düşen eşyanın halkası ile sıçraması su yüzeyindedir; damlanın çokluğu gürültünün şiddetinden gelir.
- 2,8 m ve üstündekilerin adımı ve 0,9 m'den yüksekten iniş yerden toz kaldırır. Devin adımı 14 m'ye kadar arkadaşlarının ekranını sarsar, kendisininkini sarsmaz.
- Fırlatılan eşyanın izi 3,5 m/sn üstünde görünür; yere bırakılan iz bırakmaz.
- Ayak izleri kimseyi ele vermez: sahip ve engeller onlara bakmaz.
- Kameranın dibindeki duman, nefes, nota ve boy okları soluklaşır: oyuncunun kendi çevresindekiler önünü kapatmaz.
- Ejderhanın alevi kimseyi yakmaz; hayaletin 3,5 m'lik soluk ışığı oyunu etkilemez.
- Gürültü halkası duyulma mesafesini bire bir göstermez, yalnızca şiddeti anlatır.
- Yalnızca dinleyen, karar vermeyen kod: ağdan hiçbir şey geçmez.

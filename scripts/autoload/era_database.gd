extends Node
## EraDatabase: medeniyetler, çağlar (dönemler), tarihsel bölümler, düşman
## orduları, haritalar (biyomlar) ve özel savaş taktikleri.
##
## Yapı:  Medeniyet (6)  →  Çağ (İlk / Orta / Yeni)  →  Bölümler (tarihsel savaşlar)
## "ottoman" dönemi eski sürümdeki Osmanlı demosudur; kimliği, rütbeleri,
## silahları ve ŞAHİ TOP'u aynen korunur (Türkler → Yeni Çağ).

const AGE_NAMES := ["İlk Çağ", "Orta Çağ", "Yeni Çağ"]

const CIV_ORDER := ["turks", "arabs", "french", "english", "italians", "germans"]
const CIVS := {
	"turks": {"name": "Türkler", "lang": "Türkçe", "eras": ["turk_ancient", "turk_medieval", "ottoman"]},
	"arabs": {"name": "Araplar", "lang": "Arapça", "eras": ["arab_ancient", "arab_medieval", "arab_modern"]},
	"french": {"name": "Fransızlar", "lang": "Fransızca", "eras": ["fr_ancient", "fr_medieval", "fr_modern"]},
	"english": {"name": "İngilizler", "lang": "İngilizce", "eras": ["en_ancient", "en_medieval", "en_modern"]},
	"italians": {"name": "İtalyanlar", "lang": "İtalyanca / Latince", "eras": ["it_ancient", "it_medieval", "it_modern"]},
	"germans": {"name": "Almanlar", "lang": "Almanca", "eras": ["de_ancient", "de_medieval", "de_modern"]},
}

# ------------------------------------------------------------------ DÖNEMLER
# Her dönem: ad, medeniyet, çağ, birlikler (rütbeler), taktikler, bölümler.
const ERAS := {
	# ============================================================ TÜRKLER
	"turk_ancient": {
		"name": "Orta Asya Türkleri", "civ": "turks", "age": 0,
		"subtitle": "Hunlar ve Göktürkler – bozkırın atlı okçuları",
		"implemented": true, "gunpowder": false, "voice": "turk_old", "music": "music_turk_ancient",
		"tactics": ["hilal", "atli_hucum", "ani_baskin", "sahte_ricat", "ok_yagmuru"],
		"chapters": [
			{"id": "baideng", "name": "Hunlar ve Çin – Baideng", "year": "MÖ 200", "enemy": "han", "biome": "steppe", "goal": 600,
				"desc": "Mete Han'ın atlıları Han İmparatorluğu ordusunu Baideng'de kuşatır."},
			{"id": "herat", "name": "Göktürkler ve Sâsânîler – Herat", "year": "588", "enemy": "sasanian", "biome": "arid", "goal": 800,
				"desc": "Göktürk ordusu Horasan'da Sâsânî Pers ordusuyla karşılaşır."},
			{"id": "talas", "name": "Talas Savaşı", "year": "751", "enemy": "tang", "biome": "valley", "goal": 1000,
				"desc": "Karluk Türkleri ve Abbâsîler, Tang Çin ordusunu Talas ırmağında durdurur."},
		],
	},
	"turk_medieval": {
		"name": "Selçuklular", "civ": "turks", "age": 1,
		"subtitle": "Büyük Selçuklu ve Anadolu Selçuklu orduları",
		"implemented": true, "gunpowder": false, "voice": "turk_old", "music": "music_turk_medieval",
		"tactics": ["sahte_ricat", "ok_yagmuru_selcuk", "hilal_selcuk", "gulam_hucumu"],
		"chapters": [
			{"id": "dandanakan", "name": "Dandanakan Savaşı", "year": "1040", "enemy": "ghaznavid", "biome": "desert", "goal": 600,
				"desc": "Tuğrul ve Çağrı Beyler Gazneli ordusunu Merv yakınlarında bozguna uğratır."},
			{"id": "malazgirt", "name": "Malazgirt Meydan Muharebesi", "year": "1071", "enemy": "byzantine", "biome": "plateau", "goal": 800,
				"desc": "Sultan Alparslan Bizans ordusunu hilal taktiğiyle kuşatır; Anadolu'nun kapıları açılır."},
			{"id": "miryokefalon", "name": "Miryokefalon Savaşı", "year": "1176", "enemy": "byzantine", "biome": "mountain", "goal": 1000,
				"desc": "II. Kılıç Arslan, dağ geçidinde Bizans ordusunu pusuya düşürür."},
		],
	},
	"ottoman": {
		"name": "Osmanlılar", "civ": "turks", "age": 2,
		"subtitle": "Yeniçeri Ocağı – 16. yüzyıl meydan muharebesi",
		"implemented": true, "gunpowder": true, "voice": "ottoman", "music": "music_turk_modern",
		"unlock_distance": 0,
		"player_side": "Yeniçeri",
		"enemy_faction": "Avrupa paralı askerleri (Landsknecht tarzı)",
		"special": "ottoman_cannon",
		"special_name": "ŞAHİ TOP",
		"weapons": ["yeniceri_kilici", "yeniceri_tufegi", "yeniceri_tabancasi"],
		"tactics": ["sahi_top", "yeniceri_hucumu", "piyade_hucumu"],
		"chapters": [
			{"id": "mohac", "name": "Mohaç Meydan Muharebesi", "year": "1526", "enemy": "landsknecht", "biome": "meadow", "goal": 600,
				"desc": "Kanuni Sultan Süleyman'ın ordusu Macar ve Avrupa paralı askerleriyle karşı karşıya."},
			{"id": "nigbolu", "name": "Niğbolu Savaşı", "year": "1396", "enemy": "crusader", "biome": "autumn", "goal": 800,
				"desc": "Yıldırım Bayezid, Tuna kıyısında Haçlı şövalyelerini karşılar."},
			{"id": "caldiran", "name": "Çaldıran Savaşı", "year": "1514", "enemy": "safavid", "biome": "plateau", "goal": 1000,
				"desc": "Yavuz Sultan Selim'in topçusu ve yeniçerileri Safevî ordusuna karşı."},
		],
		# Ortam / ışık (eski sürümden, değişmedi)
		"sun_color": Color(1.0, 0.66, 0.42),
		"sun_energy": 1.35,
		"sun_angle": Vector3(-16.0, -58.0, 0.0),
		"sky_top": Color(0.22, 0.25, 0.32),
		"sky_horizon": Color(0.74, 0.53, 0.4),
		"ground_horizon": Color(0.32, 0.27, 0.22),
		"fog_color": Color(0.5, 0.45, 0.42),
		"fog_density": 0.013,
		"grass_color": Color(0.27, 0.31, 0.15),
		"dirt_color": Color(0.29, 0.23, 0.17),
		"tree_color": Color(0.22, 0.27, 0.13),
		"enemy_types": ["piyade", "hafif", "dayanikli", "zirhli", "kumandan"],
	},
	# ============================================================ ARAPLAR
	"arab_ancient": {
		"name": "Eski Arap Kabileleri", "civ": "arabs", "age": 0,
		"subtitle": "Nebatîler ve çöl kabileleri",
		"implemented": true, "gunpowder": false, "voice": "arab", "music": "music_arab_ancient",
		"tactics": ["kerr_ferr", "ok_yagmuru_arap", "atli_baskin_arap"],
		"chapters": [
			{"id": "zukar", "name": "Zûkar Savaşı", "year": "609", "enemy": "sasanian", "biome": "desert", "goal": 600,
				"desc": "Arap kabileleri ilk kez Sâsânî ordusuna karşı birleşir."},
			{"id": "petra", "name": "Petra – Nebatîler ve Roma", "year": "106", "enemy": "roman", "biome": "canyon", "goal": 800,
				"desc": "Nebatî savaşçıları kızıl kayalıklarda Roma lejyonlarına direnir."},
		],
	},
	"arab_medieval": {
		"name": "Emevî ve Abbâsî Orduları", "civ": "arabs", "age": 1,
		"subtitle": "Fetihler çağının atlıları ve okçuları",
		"implemented": true, "gunpowder": false, "voice": "arab", "music": "music_arab_medieval",
		"tactics": ["cifte_kusatma", "faris_hucumu", "ok_yagmuru_arap", "kalkan_duvari_arap"],
		"chapters": [
			{"id": "yermuk", "name": "Yermük Savaşı", "year": "636", "enemy": "byzantine", "biome": "arid", "goal": 600,
				"desc": "Halid bin Velid'in atlıları Bizans ordusunu Yermük vadisinde kuşatır."},
			{"id": "kadisiye", "name": "Kadisiye Savaşı", "year": "636", "enemy": "sasanian", "biome": "desert", "goal": 800,
				"desc": "Arap ordusu Fırat kıyısında Sâsânî fil ve atlılarıyla çarpışır."},
			{"id": "hittin", "name": "Hıttîn Savaşı", "year": "1187", "enemy": "crusader", "biome": "arid", "goal": 1000,
				"desc": "Selahaddin Eyyûbî'nin ordusu susuz kalan Haçlı şövalyelerini yener."},
		],
	},
	"arab_modern": {
		"name": "Sa'dî Fas Ordusu", "civ": "arabs", "age": 2,
		"subtitle": "Kuzey Afrika'nın tüfekli piyadesi ve atlıları",
		"implemented": true, "gunpowder": true, "voice": "arab", "music": "music_arab_modern",
		"tactics": ["tufek_salvosu_arap", "faris_hucumu", "topcu_arap"],
		"chapters": [
			{"id": "mehazin", "name": "Vâdi'l-Mehâzin Savaşı", "year": "1578", "enemy": "portuguese", "biome": "arid", "goal": 700,
				"desc": "Fas ordusu, Portekiz kralının ordusunu üç kralın savaşında yener."},
			{"id": "mamora", "name": "Mamora Kuşatması", "year": "1681", "enemy": "spanish", "biome": "coast", "goal": 900,
				"desc": "Sultan İsmail'in askerleri İspanyol kalesini geri alır."},
		],
	},
	# ============================================================ FRANSIZLAR
	"fr_ancient": {
		"name": "Galyalılar", "civ": "french", "age": 0,
		"subtitle": "Kelt kabileleri Roma'ya karşı",
		"implemented": true, "gunpowder": false, "voice": "gaul", "music": "music_fr_ancient",
		"tactics": ["galya_hucumu", "cirit_yagmuru_galya", "orman_pususu_galya"],
		"chapters": [
			{"id": "gergovia", "name": "Gergovia Savaşı", "year": "MÖ 52", "enemy": "roman", "biome": "forest", "goal": 600,
				"desc": "Vercingetorix'in kabileleri Sezar'ın lejyonlarını tepeden geri püskürtür."},
			{"id": "alesia_g", "name": "Alesia Kuşatması", "year": "MÖ 52", "enemy": "roman", "biome": "meadow", "goal": 900,
				"desc": "Galya ordusu Roma surlarını yarmaya çalışır."},
		],
	},
	"fr_medieval": {
		"name": "Fransa Krallığı", "civ": "french", "age": 1,
		"subtitle": "Frank savaşçıları ve şövalyeler",
		"implemented": true, "gunpowder": false, "voice": "french_med", "music": "music_fr_medieval",
		"tactics": ["sovalye_hucumu_fr", "arbalet_salvosu_fr", "mancinik_fr"],
		"chapters": [
			{"id": "poitiers", "name": "Poitiers (Tours) Savaşı", "year": "732", "enemy": "umayyad", "biome": "autumn", "goal": 600,
				"desc": "Charles Martel'in Frank piyadesi Emevî atlılarını karşılar."},
			{"id": "bouvines", "name": "Bouvines Savaşı", "year": "1214", "enemy": "hre", "biome": "farmland", "goal": 800,
				"desc": "Kral Philippe Auguste Kutsal Roma ordusunu yener."},
			{"id": "orleans", "name": "Orléans Kuşatması", "year": "1429", "enemy": "english_med", "biome": "autumn", "goal": 1000,
				"desc": "Jeanne d'Arc'ın askerleri İngiliz kuşatmasını kırar."},
		],
	},
	"fr_modern": {
		"name": "Fransız Ordusu", "civ": "french", "age": 2,
		"subtitle": "Tüfekli hat piyadesi ve kürasiyerler",
		"implemented": true, "gunpowder": true, "voice": "french", "music": "music_fr_modern",
		"tactics": ["kolon_hucumu", "topcu_fr", "tufek_salvosu_fr", "kurasiyer_hucumu_fr"],
		"chapters": [
			{"id": "rocroi", "name": "Rocroi Savaşı", "year": "1643", "enemy": "spanish", "biome": "forest", "goal": 700,
				"desc": "Genç Condé, ünlü İspanyol terciolarını bozar."},
			{"id": "fontenoy", "name": "Fontenoy Savaşı", "year": "1745", "enemy": "british_line", "biome": "farmland", "goal": 900,
				"desc": "Fransız ordusu İngiliz piyade kolunu durdurur."},
			{"id": "austerlitz", "name": "Austerlitz Savaşı", "year": "1805", "enemy": "austrian", "biome": "snow", "goal": 1100,
				"desc": "Napolyon'un ordusu karlı tepelerde Avusturya ordusunu yener."},
		],
	},
	# ============================================================ İNGİLİZLER
	"en_ancient": {
		"name": "Britonlar", "civ": "english", "age": 0,
		"subtitle": "Britanya'nın Kelt kabileleri",
		"implemented": true, "gunpowder": false, "voice": "english", "music": "music_en_ancient",
		"tactics": ["kelt_hucumu", "cirit_yagmuru_briton", "briton_atlilari"],
		"chapters": [
			{"id": "boudica", "name": "Boudica İsyanı", "year": "60", "enemy": "roman", "biome": "forest", "goal": 600,
				"desc": "Kraliçe Boudica'nın kabileleri Roma lejyonlarına saldırır."},
			{"id": "badon", "name": "Badon Dağı Savaşı", "year": "~500", "enemy": "saxon", "biome": "meadow", "goal": 800,
				"desc": "Britonlar Sakson akıncılarını tepelerde durdurur."},
		],
	},
	"en_medieval": {
		"name": "İngiltere Krallığı", "civ": "english", "age": 1,
		"subtitle": "Kalkan duvarı, uzun yaylar ve şövalyeler",
		"implemented": true, "gunpowder": false, "voice": "english", "music": "music_en_medieval",
		"tactics": ["uzun_yay_yagmuru", "kalkan_duvari_en", "sovalye_hucumu_en"],
		"chapters": [
			{"id": "hastings", "name": "Hastings Savaşı", "year": "1066", "enemy": "norman", "biome": "meadow", "goal": 600,
				"desc": "Kral Harold'un kalkan duvarı Norman şövalyelerine karşı."},
			{"id": "crecy", "name": "Crécy Savaşı", "year": "1346", "enemy": "french_med", "biome": "farmland", "goal": 800,
				"desc": "İngiliz uzun yaycıları Fransız şövalye hücumunu dağıtır."},
			{"id": "agincourt", "name": "Agincourt Savaşı", "year": "1415", "enemy": "french_med", "biome": "autumn", "goal": 1000,
				"desc": "Çamurlu tarlada yorgun İngiliz ordusu Fransız ordusunu yener."},
		],
	},
	"en_modern": {
		"name": "Britanya Ordusu", "civ": "english", "age": 2,
		"subtitle": "Kırmızı ceketliler ve atlı dragonlar",
		"implemented": true, "gunpowder": true, "voice": "english", "music": "music_en_modern",
		"tactics": ["tufek_salvosu_en", "topcu_en", "suvari_hucumu_en", "kare_duzeni"],
		"chapters": [
			{"id": "blenheim", "name": "Blenheim Savaşı", "year": "1704", "enemy": "french_line", "biome": "farmland", "goal": 800,
				"desc": "Marlborough Dükü'nün ordusu Tuna kıyısında Fransız ordusunu yener."},
			{"id": "waterloo", "name": "Waterloo Savaşı", "year": "1815", "enemy": "french_line", "biome": "farmland", "goal": 1000,
				"desc": "Wellington'ın piyadesi Napolyon'un son hücumlarını karşılar."},
		],
	},
	# ============================================================ İTALYANLAR
	"it_ancient": {
		"name": "Roma Cumhuriyeti ve İmparatorluğu", "civ": "italians", "age": 0,
		"subtitle": "Lejyonlar – kalkan duvarı ve pilumlar",
		"implemented": true, "gunpowder": false, "voice": "latin", "music": "music_it_ancient",
		"tactics": ["pilum_yagmuru", "testudo", "lejyon_hucumu", "onager"],
		"chapters": [
			{"id": "zama", "name": "Zama Savaşı", "year": "MÖ 202", "enemy": "carthage", "biome": "arid", "goal": 600,
				"desc": "Scipio'nun lejyonları Hannibal'in ordusuna karşı."},
			{"id": "alesia_r", "name": "Alesia Kuşatması", "year": "MÖ 52", "enemy": "gaul", "biome": "meadow", "goal": 900,
				"desc": "Sezar'ın lejyonları Galya kabilelerinin büyük saldırısını karşılar."},
		],
	},
	"it_medieval": {
		"name": "İtalyan Şehir Devletleri", "civ": "italians", "age": 1,
		"subtitle": "Lombard Birliği, Cenevizli arbaletçiler, condottieri",
		"implemented": true, "gunpowder": false, "voice": "italian", "music": "music_it_medieval",
		"tactics": ["ceneviz_arbaleti", "condottieri_hucumu", "mancinik_it"],
		"chapters": [
			{"id": "legnano", "name": "Legnano Savaşı", "year": "1176", "enemy": "hre", "biome": "farmland", "goal": 700,
				"desc": "Lombard Birliği'nin milisleri Barbarossa'nın şövalyelerini durdurur."},
			{"id": "fornovo", "name": "Fornovo Savaşı", "year": "1495", "enemy": "renaissance_fr", "biome": "meadow", "goal": 900,
				"desc": "İtalyan birliği Fransız ordusunu Taro ırmağında karşılar."},
		],
	},
	"it_modern": {
		"name": "İtalyan Orduları", "civ": "italians", "age": 2,
		"subtitle": "Arkebüzcüler ve bersaglieri",
		"implemented": true, "gunpowder": true, "voice": "italian", "music": "music_it_modern",
		"tactics": ["arkebuz_salvosu", "topcu_it", "mizrak_duvari"],
		"chapters": [
			{"id": "pavia", "name": "Pavia Savaşı", "year": "1525", "enemy": "renaissance_fr", "biome": "forest", "goal": 700,
				"desc": "Arkebüzcüler Fransız şövalyelerini av parkında yener."},
			{"id": "solferino", "name": "Solferino Savaşı", "year": "1859", "enemy": "austrian", "biome": "farmland", "goal": 900,
				"desc": "İtalyan birliği yolunda Avusturya ordusuna karşı büyük meydan savaşı."},
		],
	},
	# ============================================================ ALMANLAR
	"de_ancient": {
		"name": "Cermen Kabileleri", "civ": "germans", "age": 0,
		"subtitle": "Ormanın savaşçıları",
		"implemented": true, "gunpowder": false, "voice": "german", "music": "music_de_ancient",
		"tactics": ["orman_pususu", "cermen_hucumu", "kalkan_duvari_de", "cirit_yagmuru_de"],
		"chapters": [
			{"id": "teutoburg", "name": "Teutoburg Ormanı Savaşı", "year": "9", "enemy": "roman", "biome": "forest", "goal": 700,
				"desc": "Arminius'un kabileleri üç Roma lejyonunu orman yolunda pusuya düşürür."},
			{"id": "arausio", "name": "Arausio Savaşı", "year": "MÖ 105", "enemy": "roman", "biome": "meadow", "goal": 900,
				"desc": "Kimber ve Töton kabileleri Rhône kıyısında Roma ordusunu yener."},
		],
	},
	"de_medieval": {
		"name": "Kutsal Roma-Cermen İmparatorluğu", "civ": "germans", "age": 1,
		"subtitle": "Ağır zırhlı şövalyeler ve arbaletçiler",
		"implemented": true, "gunpowder": false, "voice": "german", "music": "music_de_medieval",
		"tactics": ["sovalye_hucumu_de", "arbalet_salvosu_de", "mancinik_de"],
		"chapters": [
			{"id": "lechfeld", "name": "Lechfeld Savaşı", "year": "955", "enemy": "magyar", "biome": "meadow", "goal": 700,
				"desc": "I. Otto'nun ağır atlıları Macar atlı okçularına karşı."},
			{"id": "grunwald", "name": "Grunwald Savaşı", "year": "1410", "enemy": "polish", "biome": "forest", "goal": 900,
				"desc": "Töton şövalyeleri Leh-Litvanya ordusuyla çarpışır."},
		],
	},
	"de_modern": {
		"name": "Alman Devletleri ve Prusya", "civ": "germans", "age": 2,
		"subtitle": "Disiplinli tüfekli piyade ve kürasiyerler",
		"implemented": true, "gunpowder": true, "voice": "german", "music": "music_de_modern",
		"tactics": ["prusya_salvosu", "topcu_de", "kurasiyer_hucumu_de", "egik_duzen"],
		"chapters": [
			{"id": "breitenfeld", "name": "Breitenfeld Savaşı", "year": "1631", "enemy": "swedish", "biome": "farmland", "goal": 700,
				"desc": "Otuz Yıl Savaşları'nın büyük meydan muharebesi."},
			{"id": "leuthen", "name": "Leuthen Savaşı", "year": "1757", "enemy": "austrian", "biome": "snow", "goal": 900,
				"desc": "Büyük Friedrich eğik düzen taktiğiyle karlı ovada Avusturyalıları yener."},
			{"id": "leipzig", "name": "Leipzig (Milletler) Savaşı", "year": "1813", "enemy": "french_line", "biome": "autumn", "goal": 1100,
				"desc": "Müttefik ordular Napolyon'u Leipzig önlerinde yener."},
		],
	},
}

## Eski kodla uyum: düz liste (bütün dönemler, medeniyet sırasıyla)
const ERA_ORDER := ["turk_ancient", "turk_medieval", "ottoman", "arab_ancient", "arab_medieval", "arab_modern",
	"fr_ancient", "fr_medieval", "fr_modern", "en_ancient", "en_medieval", "en_modern",
	"it_ancient", "it_medieval", "it_modern", "de_ancient", "de_medieval", "de_modern"]

# ------------------------------------------------------------------ BİRLİKLER (rütbeler)
# Osmanlı rütbeleri RankDatabase'de (eski sürüm) durur. Diğer dönemler burada.
# outfit "kit:kademe" biçimindedir (bkz. StyleDatabase). mounted = atlı birlik.
const UNITS := {
	"turk_ancient": [
		{"id": "ceri", "name": "Çeri", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "turk_ancient:0", "mounted": false,
			"desc": "Bozkır ordusunun piyade askeri. Keçe börk, deri zırh.", "sleeve": Color(0.45, 0.32, 0.18), "cuff": Color(0.3, 0.2, 0.12)},
		{"id": "alp", "name": "Alp", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "turk_ancient:1", "mounted": true,
			"desc": "Kahraman atlı okçu. Atının üstünde ok ve kılıç kullanır.", "sleeve": Color(0.5, 0.15, 0.1), "cuff": Color(0.6, 0.5, 0.3)},
		{"id": "tarkan", "name": "Tarkan", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "turk_ancient:2", "mounted": true,
			"desc": "Seçkin süvari. Pullu (lamel) zırh, sivri miğfer.", "sleeve": Color(0.4, 0.4, 0.42), "cuff": Color(0.7, 0.55, 0.25)},
		{"id": "bey", "name": "Bey", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "turk_ancient:3", "mounted": true,
			"desc": "Ordunun komutanı. Altın süslemeli zırh ve kurt başlı sancak.", "sleeve": Color(0.15, 0.25, 0.45), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"turk_medieval": [
		{"id": "turkmen", "name": "Türkmen Atlısı", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "turk_medieval:0", "mounted": true,
			"desc": "Hafif atlı Türkmen savaşçısı. Hızlı ve çevik.", "sleeve": Color(0.4, 0.3, 0.2), "cuff": Color(0.55, 0.12, 0.1)},
		{"id": "akinci", "name": "Uç Akıncısı", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "turk_medieval:1", "mounted": true,
			"desc": "Sınır boylarının gözüpek atlısı.", "sleeve": Color(0.55, 0.12, 0.08), "cuff": Color(0.6, 0.5, 0.3)},
		{"id": "gulam", "name": "Gulam", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "turk_medieval:2", "mounted": true,
			"desc": "Sultanın ağır zırhlı muhafız süvarisi.", "sleeve": Color(0.42, 0.42, 0.45), "cuff": Color(0.75, 0.6, 0.3)},
		{"id": "emir", "name": "Emir", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "turk_medieval:3", "mounted": true,
			"desc": "Selçuklu ordu komutanı. Sarıklı miğfer, ipek kaftan.", "sleeve": Color(0.1, 0.35, 0.3), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"arab_ancient": [
		{"id": "bedevi", "name": "Bedevî Savaşçı", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "arab_ancient:0", "mounted": false,
			"desc": "Çölün dayanıklı savaşçısı.", "sleeve": Color(0.8, 0.75, 0.62), "cuff": Color(0.5, 0.35, 0.2)},
		{"id": "rami", "name": "Râmî (Okçu)", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "arab_ancient:1", "mounted": false,
			"desc": "Kabile okçusu, keskin nişancı.", "sleeve": Color(0.6, 0.45, 0.3), "cuff": Color(0.3, 0.2, 0.12)},
		{"id": "faris_a", "name": "Fâris", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "arab_ancient:2", "mounted": true,
			"desc": "Atlı kabile savaşçısı.", "sleeve": Color(0.45, 0.45, 0.47), "cuff": Color(0.6, 0.12, 0.1)},
		{"id": "seyh", "name": "Şeyh", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "arab_ancient:3", "mounted": true,
			"desc": "Kabile reisi ve ordu önderi.", "sleeve": Color(0.15, 0.15, 0.2), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"arab_medieval": [
		{"id": "mucahid", "name": "Mücahid", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "arab_medieval:0", "mounted": false,
			"desc": "Fetih ordusunun piyade askeri. Zincir zırh, yuvarlak kalkan.", "sleeve": Color(0.75, 0.72, 0.62), "cuff": Color(0.35, 0.35, 0.37)},
		{"id": "faris_m", "name": "Fâris", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "arab_medieval:1", "mounted": true,
			"desc": "Mızraklı ve kılıçlı Arap atlısı.", "sleeve": Color(0.4, 0.4, 0.42), "cuff": Color(0.1, 0.3, 0.2)},
		{"id": "memluk", "name": "Memlûk", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "arab_medieval:2", "mounted": true,
			"desc": "Seçkin ağır süvari. Okta ve kılıçta usta.", "sleeve": Color(0.55, 0.45, 0.2), "cuff": Color(0.7, 0.1, 0.08)},
		{"id": "emir_a", "name": "Emîr", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "arab_medieval:3", "mounted": true,
			"desc": "Ordu komutanı. İpek kaftan ve sarıklı miğfer.", "sleeve": Color(0.1, 0.25, 0.15), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"arab_modern": [
		{"id": "askeri", "name": "Fas Piyadesi", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "arab_modern:0", "mounted": false,
			"desc": "Cellabeli, fitilli tüfekli piyade.", "sleeve": Color(0.78, 0.74, 0.65), "cuff": Color(0.5, 0.15, 0.1)},
		{"id": "tufekci", "name": "Tüfekçi", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "arab_modern:1", "mounted": false,
			"desc": "Uzun namlulu tüfeğin ustası.", "sleeve": Color(0.55, 0.12, 0.1), "cuff": Color(0.8, 0.7, 0.4)},
		{"id": "fas_suvari", "name": "Fas Süvarisi", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "arab_modern:2", "mounted": true,
			"desc": "Hızlı ve tüfekli atlı.", "sleeve": Color(0.2, 0.3, 0.5), "cuff": Color(0.85, 0.75, 0.5)},
		{"id": "kaid", "name": "Kâid", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "arab_modern:3", "mounted": true,
			"desc": "Ordu komutanı.", "sleeve": Color(0.1, 0.3, 0.15), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"fr_ancient": [
		{"id": "galyali", "name": "Galyalı Savaşçı", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "gaul:0", "mounted": false,
			"desc": "Kareli pantolon, oval kalkan, uzun kılıç.", "sleeve": Color(0.35, 0.45, 0.2), "cuff": Color(0.6, 0.45, 0.2)},
		{"id": "soylu_g", "name": "Soylu Savaşçı", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "gaul:1", "mounted": false,
			"desc": "Zincir zırhlı, tunç miğferli kabile seçkini.", "sleeve": Color(0.4, 0.4, 0.42), "cuff": Color(0.7, 0.5, 0.2)},
		{"id": "galya_atli", "name": "Galya Atlısı", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "gaul:2", "mounted": true,
			"desc": "Kelt atlı savaşçısı.", "sleeve": Color(0.45, 0.2, 0.12), "cuff": Color(0.7, 0.55, 0.25)},
		{"id": "reis_g", "name": "Kabile Reisi", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "gaul:3", "mounted": true,
			"desc": "Kanatlı miğferli Galya önderi.", "sleeve": Color(0.55, 0.12, 0.1), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"fr_medieval": [
		{"id": "sergent", "name": "Piyade (Sergent)", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "fr_medieval:0", "mounted": false,
			"desc": "Kapitone zırhlı kral piyadesi.", "sleeve": Color(0.15, 0.2, 0.45), "cuff": Color(0.75, 0.65, 0.3)},
		{"id": "arbaletci_fr", "name": "Arbaletçi", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "fr_medieval:1", "mounted": false,
			"desc": "Zincir zırhlı arbaletçi.", "sleeve": Color(0.4, 0.4, 0.42), "cuff": Color(0.15, 0.2, 0.45)},
		{"id": "sovalye_fr", "name": "Şövalye", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "fr_medieval:2", "mounted": true,
			"desc": "Plaka zırhlı ağır süvari.", "sleeve": Color(0.6, 0.6, 0.63), "cuff": Color(0.15, 0.2, 0.45)},
		{"id": "senyor", "name": "Senyör", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "fr_medieval:3", "mounted": true,
			"desc": "Zambak armalı komutan şövalye.", "sleeve": Color(0.12, 0.18, 0.5), "cuff": Color(0.9, 0.75, 0.3)},
	],
	"fr_modern": [
		{"id": "fusilier", "name": "Fusilier (Piyade)", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "fr_modern:0", "mounted": false,
			"desc": "Mavi ceketli hat piyadesi.", "sleeve": Color(0.12, 0.18, 0.45), "cuff": Color(0.75, 0.1, 0.08)},
		{"id": "grenadier_fr", "name": "Grenadier", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "fr_modern:1", "mounted": false,
			"desc": "Uzun boylu seçkin piyade, ayı postu başlık.", "sleeve": Color(0.12, 0.18, 0.45), "cuff": Color(0.9, 0.9, 0.88)},
		{"id": "cuirassier_fr", "name": "Kürasiyer", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "fr_modern:2", "mounted": true,
			"desc": "Göğüs zırhlı ağır süvari.", "sleeve": Color(0.12, 0.18, 0.45), "cuff": Color(0.7, 0.7, 0.72)},
		{"id": "officier", "name": "Subay", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "fr_modern:3", "mounted": true,
			"desc": "İki köşeli şapkalı Fransız subayı.", "sleeve": Color(0.1, 0.14, 0.38), "cuff": Color(0.9, 0.75, 0.3)},
	],
	"en_ancient": [
		{"id": "briton", "name": "Briton Savaşçısı", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "briton:0", "mounted": false,
			"desc": "Mavi boyalı, kalkanlı Kelt savaşçısı.", "sleeve": Color(0.3, 0.35, 0.5), "cuff": Color(0.5, 0.35, 0.2)},
		{"id": "kelt_mizrak", "name": "Kelt Mızrakçısı", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "briton:1", "mounted": false,
			"desc": "Zincir zırhlı kabile seçkini.", "sleeve": Color(0.4, 0.4, 0.42), "cuff": Color(0.6, 0.45, 0.2)},
		{"id": "briton_atli", "name": "Briton Atlısı", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "briton:2", "mounted": true,
			"desc": "Kelt atlı savaşçısı.", "sleeve": Color(0.2, 0.35, 0.2), "cuff": Color(0.7, 0.55, 0.25)},
		{"id": "reis_b", "name": "Kabile Reisi", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "briton:3", "mounted": true,
			"desc": "Britanya kabilelerinin önderi.", "sleeve": Color(0.5, 0.1, 0.1), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"en_medieval": [
		{"id": "man_at_arms", "name": "Piyade (Man-at-arms)", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "en_medieval:0", "mounted": false,
			"desc": "Kapitone zırh ve tencere miğferli piyade.", "sleeve": Color(0.55, 0.1, 0.08), "cuff": Color(0.8, 0.7, 0.4)},
		{"id": "longbowman", "name": "Uzun Yaycı", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "en_medieval:1", "mounted": false,
			"desc": "Ünlü İngiliz uzun yay okçusu.", "sleeve": Color(0.3, 0.38, 0.2), "cuff": Color(0.5, 0.35, 0.2)},
		{"id": "sovalye_en", "name": "Şövalye", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "en_medieval:2", "mounted": true,
			"desc": "Plaka zırhlı İngiliz şövalyesi.", "sleeve": Color(0.6, 0.6, 0.63), "cuff": Color(0.6, 0.08, 0.08)},
		{"id": "lord", "name": "Lord", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "en_medieval:3", "mounted": true,
			"desc": "Aslan armalı komutan.", "sleeve": Color(0.6, 0.08, 0.08), "cuff": Color(0.9, 0.75, 0.3)},
	],
	"en_modern": [
		{"id": "redcoat", "name": "Kırmızı Ceketli Piyade", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "en_modern:0", "mounted": false,
			"desc": "Brown Bess tüfekli İngiliz hat piyadesi.", "sleeve": Color(0.65, 0.08, 0.06), "cuff": Color(0.15, 0.2, 0.45)},
		{"id": "grenadier_en", "name": "Grenadier", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "en_modern:1", "mounted": false,
			"desc": "Seçkin İngiliz piyadesi.", "sleeve": Color(0.65, 0.08, 0.06), "cuff": Color(0.9, 0.9, 0.88)},
		{"id": "dragoon", "name": "Dragon (Atlı)", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "en_modern:2", "mounted": true,
			"desc": "Kılıçlı ağır süvari.", "sleeve": Color(0.65, 0.08, 0.06), "cuff": Color(0.9, 0.8, 0.4)},
		{"id": "officer_en", "name": "Subay", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "en_modern:3", "mounted": true,
			"desc": "Britanya ordusu subayı.", "sleeve": Color(0.6, 0.06, 0.06), "cuff": Color(0.9, 0.75, 0.3)},
	],
	"it_ancient": [
		{"id": "hastatus", "name": "Lejyoner (Hastatus)", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "roman:0", "mounted": false,
			"desc": "Gladius ve scutum kalkanlı genç lejyoner.", "sleeve": Color(0.62, 0.1, 0.08), "cuff": Color(0.6, 0.5, 0.3)},
		{"id": "principes", "name": "Kıdemli Lejyoner", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "roman:1", "mounted": false,
			"desc": "Şerit zırhlı (lorica) tecrübeli asker.", "sleeve": Color(0.62, 0.1, 0.08), "cuff": Color(0.5, 0.5, 0.52)},
		{"id": "centurio", "name": "Centurio", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "roman:2", "mounted": false,
			"desc": "Yüz askerin komutanı; enine sorguçlu miğfer.", "sleeve": Color(0.6, 0.6, 0.63), "cuff": Color(0.62, 0.1, 0.08)},
		{"id": "legatus", "name": "Legatus", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "roman:3", "mounted": true,
			"desc": "Lejyon komutanı. Kızıl pelerin, tunç göğüslük.", "sleeve": Color(0.55, 0.06, 0.06), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"it_medieval": [
		{"id": "milis", "name": "Şehir Milisi", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "it_medieval:0", "mounted": false,
			"desc": "Lombard Birliği'nin mızraklı milisi.", "sleeve": Color(0.75, 0.72, 0.65), "cuff": Color(0.6, 0.1, 0.08)},
		{"id": "arbaletci_it", "name": "Ceneviz Arbaletçisi", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "it_medieval:1", "mounted": false,
			"desc": "Avrupa'nın en ünlü arbaletçileri.", "sleeve": Color(0.85, 0.85, 0.82), "cuff": Color(0.7, 0.08, 0.08)},
		{"id": "condottiero", "name": "Condottiero Atlısı", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "it_medieval:2", "mounted": true,
			"desc": "Paralı ağır süvari.", "sleeve": Color(0.6, 0.6, 0.63), "cuff": Color(0.2, 0.4, 0.25)},
		{"id": "capitano", "name": "Condottiero Kaptanı", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "it_medieval:3", "mounted": true,
			"desc": "Paralı ordunun komutanı.", "sleeve": Color(0.3, 0.1, 0.25), "cuff": Color(0.9, 0.75, 0.3)},
	],
	"it_modern": [
		{"id": "archibugiere", "name": "Arkebüzcü", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "it_modern:0", "mounted": false,
			"desc": "Arkebüzlü piyade.", "sleeve": Color(0.2, 0.35, 0.25), "cuff": Color(0.75, 0.7, 0.6)},
		{"id": "fante", "name": "Fante (Piyade)", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "it_modern:1", "mounted": false,
			"desc": "Tüfekli İtalyan piyadesi.", "sleeve": Color(0.15, 0.2, 0.4), "cuff": Color(0.75, 0.1, 0.08)},
		{"id": "bersagliere", "name": "Bersagliere", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "it_modern:2", "mounted": false,
			"desc": "Tüylü şapkalı hızlı nişancı.", "sleeve": Color(0.12, 0.15, 0.3), "cuff": Color(0.75, 0.1, 0.08)},
		{"id": "ufficiale", "name": "Subay", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "it_modern:3", "mounted": true,
			"desc": "Atlı İtalyan subayı.", "sleeve": Color(0.1, 0.14, 0.3), "cuff": Color(0.9, 0.75, 0.3)},
	],
	"de_ancient": [
		{"id": "cermen", "name": "Cermen Savaşçısı", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "german_tribe:0", "mounted": false,
			"desc": "Framea mızraklı orman savaşçısı.", "sleeve": Color(0.4, 0.33, 0.25), "cuff": Color(0.3, 0.22, 0.15)},
		{"id": "framea", "name": "Seçkin Savaşçı", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "german_tribe:1", "mounted": false,
			"desc": "Zincir zırhlı kabile seçkini.", "sleeve": Color(0.4, 0.4, 0.42), "cuff": Color(0.45, 0.3, 0.15)},
		{"id": "cermen_atli", "name": "Cermen Atlısı", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "german_tribe:2", "mounted": true,
			"desc": "Hızlı kabile atlısı.", "sleeve": Color(0.3, 0.25, 0.2), "cuff": Color(0.6, 0.45, 0.2)},
		{"id": "reis_c", "name": "Kabile Reisi", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "german_tribe:3", "mounted": true,
			"desc": "Kurt postlu kabile önderi.", "sleeve": Color(0.45, 0.42, 0.4), "cuff": Color(0.85, 0.68, 0.3)},
	],
	"de_medieval": [
		{"id": "fussknecht", "name": "Piyade (Fußknecht)", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "de_medieval:0", "mounted": false,
			"desc": "Mızraklı İmparatorluk piyadesi.", "sleeve": Color(0.85, 0.75, 0.2), "cuff": Color(0.1, 0.1, 0.1)},
		{"id": "armbruster", "name": "Arbaletçi", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "de_medieval:1", "mounted": false,
			"desc": "Ağır arbaletli asker.", "sleeve": Color(0.4, 0.4, 0.42), "cuff": Color(0.85, 0.75, 0.2)},
		{"id": "ordensritter", "name": "Töton Şövalyesi", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "de_medieval:2", "mounted": true,
			"desc": "Beyaz pelerinli ağır zırhlı şövalye.", "sleeve": Color(0.9, 0.9, 0.88), "cuff": Color(0.1, 0.1, 0.1)},
		{"id": "komtur", "name": "Komtur", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "de_medieval:3", "mounted": true,
			"desc": "Tarikat komutanı.", "sleeve": Color(0.1, 0.1, 0.1), "cuff": Color(0.9, 0.75, 0.3)},
	],
	"de_modern": [
		{"id": "musketier", "name": "Musketier", "price": 0, "hp": 100.0, "dmg": 1.0, "outfit": "de_modern:0", "mounted": false,
			"desc": "Prusya mavisi ceketli tüfekli piyade.", "sleeve": Color(0.1, 0.15, 0.35), "cuff": Color(0.7, 0.1, 0.08)},
		{"id": "grenadier_de", "name": "Grenadier", "price": 800, "hp": 130.0, "dmg": 1.1, "outfit": "de_modern:1", "mounted": false,
			"desc": "Sivri metal başlıklı seçkin piyade.", "sleeve": Color(0.1, 0.15, 0.35), "cuff": Color(0.85, 0.75, 0.3)},
		{"id": "kurassier", "name": "Kürasiyer", "price": 2200, "hp": 165.0, "dmg": 1.22, "outfit": "de_modern:2", "mounted": true,
			"desc": "Beyaz ceketli, göğüs zırhlı ağır süvari.", "sleeve": Color(0.9, 0.88, 0.82), "cuff": Color(0.7, 0.7, 0.72)},
		{"id": "offizier", "name": "Subay (Offizier)", "price": 4500, "hp": 200.0, "dmg": 1.35, "outfit": "de_modern:3", "mounted": true,
			"desc": "Prusya ordusu subayı.", "sleeve": Color(0.08, 0.12, 0.3), "cuff": Color(0.9, 0.75, 0.3)},
	],
}

# ------------------------------------------------------------------ DÜŞMANLAR
## Osmanlı (Mohaç) bölümünün düşmanları – eski sürümden aynen.
## hp = can, speed = koşu hızı (m/sn), armor = gövde hasar azaltma,
## meter = özel saldırı göstergesine katkı, coins = verdiği para.
const ENEMY_TYPES := {
	"piyade": {"name": "Piyade", "hp": 70.0, "speed": 4.2, "armor": 0.0,
		"meter": 9.0, "coins": 5, "weight": 10.0, "min_level": 0, "outfit": "landsknecht"},
	"hafif": {"name": "Hafif Asker", "hp": 45.0, "speed": 6.6, "armor": 0.0,
		"meter": 8.0, "coins": 6, "weight": 5.0, "min_level": 0, "outfit": "light"},
	"dayanikli": {"name": "Kıdemli Asker", "hp": 130.0, "speed": 3.8, "armor": 0.1,
		"meter": 12.0, "coins": 9, "weight": 4.0, "min_level": 1, "outfit": "veteran"},
	"zirhli": {"name": "Ağır Zırhlı", "hp": 200.0, "speed": 2.9, "armor": 0.45,
		"meter": 16.0, "coins": 14, "weight": 3.0, "min_level": 2, "outfit": "armored"},
	"kumandan": {"name": "Kumandan", "hp": 160.0, "speed": 4.6, "armor": 0.25,
		"meter": 30.0, "coins": 30, "weight": 1.0, "min_level": 3, "outfit": "officer"},
}

## Diğer ordular için asker rolleri (temel değerler). tier = görünüm kademesi.
const ROLES := {
	"levy": {"name": "Hafif Asker", "hp": 48.0, "speed": 6.2, "armor": 0.0, "meter": 8.0, "coins": 6, "weight": 5.0, "min_level": 0, "tier": 0},
	"infantry": {"name": "Piyade", "hp": 70.0, "speed": 4.3, "armor": 0.0, "meter": 9.0, "coins": 5, "weight": 10.0, "min_level": 0, "tier": 1},
	"veteran": {"name": "Kıdemli Asker", "hp": 130.0, "speed": 3.8, "armor": 0.12, "meter": 12.0, "coins": 9, "weight": 4.0, "min_level": 1, "tier": 1},
	"archer": {"name": "Uzak Menzilli", "hp": 55.0, "speed": 4.2, "armor": 0.0, "meter": 10.0, "coins": 8, "weight": 3.0, "min_level": 1, "tier": 0},
	"heavy": {"name": "Ağır Zırhlı", "hp": 200.0, "speed": 2.9, "armor": 0.45, "meter": 16.0, "coins": 14, "weight": 3.0, "min_level": 2, "tier": 2},
	"cavalry": {"name": "Atlı", "hp": 150.0, "speed": 8.2, "armor": 0.2, "meter": 18.0, "coins": 16, "weight": 2.0, "min_level": 2, "tier": 2},
	"officer": {"name": "Komutan", "hp": 160.0, "speed": 4.6, "armor": 0.25, "meter": 30.0, "coins": 30, "weight": 1.0, "min_level": 3, "tier": 3},
}

## Düşman orduları: görünüm kiti, uzak menzil silahı, atlısı var mı.
const FACTIONS := {
	"landsknecht": {"name": "Avrupa paralı askerleri (Landsknecht)", "legacy": true},
	"han": {"name": "Han Çin ordusu", "kit": "chinese", "ranged": "crossbow", "cavalry": true},
	"tang": {"name": "Tang Çin ordusu", "kit": "chinese_tang", "ranged": "bow", "cavalry": true},
	"sasanian": {"name": "Sâsânî Pers ordusu", "kit": "sasanian", "ranged": "bow", "cavalry": true},
	"ghaznavid": {"name": "Gazneli ordusu", "kit": "ghaznavid", "ranged": "bow", "cavalry": true},
	"byzantine": {"name": "Bizans ordusu", "kit": "byzantine", "ranged": "bow", "cavalry": true},
	"crusader": {"name": "Haçlı şövalyeleri", "kit": "crusader", "ranged": "crossbow", "cavalry": true},
	"safavid": {"name": "Safevî kızılbaş ordusu", "kit": "safavid", "ranged": "musket", "cavalry": true},
	"roman": {"name": "Roma lejyonları", "kit": "roman", "ranged": "javelin", "cavalry": false},
	"carthage": {"name": "Kartaca ordusu", "kit": "carthage", "ranged": "javelin", "cavalry": true},
	"gaul": {"name": "Galya kabileleri", "kit": "gaul", "ranged": "javelin", "cavalry": true},
	"saxon": {"name": "Sakson akıncıları", "kit": "saxon", "ranged": "javelin", "cavalry": false},
	"umayyad": {"name": "Emevî ordusu", "kit": "umayyad", "ranged": "bow", "cavalry": true},
	"english_med": {"name": "İngiliz ordusu", "kit": "en_medieval", "ranged": "bow", "cavalry": true},
	"french_med": {"name": "Fransız şövalyeleri", "kit": "fr_medieval", "ranged": "crossbow", "cavalry": true},
	"hre": {"name": "Kutsal Roma İmparatorluğu ordusu", "kit": "de_medieval", "ranged": "crossbow", "cavalry": true},
	"norman": {"name": "Norman ordusu", "kit": "norman", "ranged": "bow", "cavalry": true},
	"magyar": {"name": "Macar atlı okçuları", "kit": "magyar", "ranged": "bow", "cavalry": true},
	"polish": {"name": "Leh-Litvanya ordusu", "kit": "polish", "ranged": "crossbow", "cavalry": true},
	"portuguese": {"name": "Portekiz ordusu", "kit": "portuguese", "ranged": "musket", "cavalry": true},
	"spanish": {"name": "İspanyol tercioları", "kit": "tercio", "ranged": "musket", "cavalry": false},
	"british_line": {"name": "Britanya hat piyadesi", "kit": "en_modern", "ranged": "musket", "cavalry": true},
	"french_line": {"name": "Fransız ordusu", "kit": "fr_modern", "ranged": "musket", "cavalry": true},
	"austrian": {"name": "Avusturya ordusu", "kit": "austrian", "ranged": "musket", "cavalry": true},
	"swedish": {"name": "İsveç ordusu", "kit": "swedish", "ranged": "musket", "cavalry": true},
	"renaissance_fr": {"name": "Fransız Rönesans ordusu", "kit": "renaissance_fr", "ranged": "musket", "cavalry": true},
}

# ------------------------------------------------------------------ HARİTALAR (biyomlar)
const BIOMES := {
	"meadow": {"name": "Yeşil ova", "grass": Color(0.27, 0.31, 0.15), "dirt": Color(0.29, 0.23, 0.17), "tree": Color(0.22, 0.27, 0.13),
		"sky_top": Color(0.22, 0.25, 0.32), "sky_horizon": Color(0.74, 0.53, 0.4), "ground_horizon": Color(0.32, 0.27, 0.22),
		"fog": Color(0.5, 0.45, 0.42), "fog_density": 0.013, "sun": Color(1.0, 0.66, 0.42), "sun_energy": 1.35, "sun_angle": Vector3(-16, -58, 0),
		"trees": ["oak_a", "oak_b", "cypress", "dead_tree_a", "dead_tree_b"], "tree_count": 14, "camp": "tent", "rocks": 1.0, "horizon": Color(0.24, 0.24, 0.25)},
	"autumn": {"name": "Sonbahar ovası", "grass": Color(0.36, 0.3, 0.14), "dirt": Color(0.3, 0.22, 0.15), "tree": Color(0.52, 0.3, 0.1),
		"sky_top": Color(0.28, 0.29, 0.33), "sky_horizon": Color(0.72, 0.56, 0.42), "ground_horizon": Color(0.34, 0.27, 0.2),
		"fog": Color(0.55, 0.48, 0.42), "fog_density": 0.016, "sun": Color(1.0, 0.7, 0.45), "sun_energy": 1.25, "sun_angle": Vector3(-18, -40, 0),
		"trees": ["oak_a", "oak_b", "dead_tree_a", "dead_tree_b", "oak_a"], "tree_count": 14, "camp": "tent", "rocks": 1.0, "horizon": Color(0.27, 0.25, 0.24)},
	"farmland": {"name": "Tarlalar", "grass": Color(0.38, 0.38, 0.17), "dirt": Color(0.33, 0.26, 0.18), "tree": Color(0.24, 0.3, 0.14),
		"sky_top": Color(0.3, 0.4, 0.55), "sky_horizon": Color(0.75, 0.7, 0.6), "ground_horizon": Color(0.35, 0.32, 0.25),
		"fog": Color(0.62, 0.6, 0.56), "fog_density": 0.011, "sun": Color(1.0, 0.85, 0.65), "sun_energy": 1.45, "sun_angle": Vector3(-28, -35, 0),
		"trees": ["oak_a", "oak_b", "haystack", "haystack", "cypress"], "tree_count": 12, "camp": "tent", "rocks": 0.6, "horizon": Color(0.3, 0.32, 0.3)},
	"forest": {"name": "Sık orman", "grass": Color(0.18, 0.25, 0.11), "dirt": Color(0.24, 0.19, 0.13), "tree": Color(0.14, 0.22, 0.1),
		"sky_top": Color(0.25, 0.3, 0.35), "sky_horizon": Color(0.55, 0.55, 0.5), "ground_horizon": Color(0.2, 0.22, 0.18),
		"fog": Color(0.38, 0.42, 0.38), "fog_density": 0.022, "sun": Color(0.95, 0.85, 0.65), "sun_energy": 1.1, "sun_angle": Vector3(-30, -50, 0),
		"trees": ["pine_a", "pine_b", "oak_a", "pine_a", "oak_b", "pine_b"], "tree_count": 30, "camp": "tent", "rocks": 1.0, "horizon": Color(0.16, 0.2, 0.15)},
	"steppe": {"name": "Bozkır", "grass": Color(0.45, 0.42, 0.22), "dirt": Color(0.4, 0.33, 0.22), "tree": Color(0.3, 0.33, 0.16),
		"sky_top": Color(0.25, 0.42, 0.66), "sky_horizon": Color(0.78, 0.74, 0.62), "ground_horizon": Color(0.45, 0.4, 0.3),
		"fog": Color(0.7, 0.68, 0.6), "fog_density": 0.008, "sun": Color(1.0, 0.88, 0.66), "sun_energy": 1.55, "sun_angle": Vector3(-26, -60, 0),
		"trees": ["bush", "bush", "balbal", "dead_tree_b", "bush"], "tree_count": 9, "camp": "yurt", "rocks": 1.2, "horizon": Color(0.36, 0.38, 0.42)},
	"plateau": {"name": "Yayla", "grass": Color(0.4, 0.38, 0.2), "dirt": Color(0.36, 0.3, 0.21), "tree": Color(0.25, 0.3, 0.14),
		"sky_top": Color(0.28, 0.38, 0.55), "sky_horizon": Color(0.76, 0.66, 0.52), "ground_horizon": Color(0.4, 0.35, 0.27),
		"fog": Color(0.62, 0.58, 0.52), "fog_density": 0.01, "sun": Color(1.0, 0.8, 0.55), "sun_energy": 1.45, "sun_angle": Vector3(-20, -45, 0),
		"trees": ["bush", "dead_tree_a", "rock_big", "bush", "cypress"], "tree_count": 9, "camp": "tent", "rocks": 1.5, "horizon": Color(0.38, 0.36, 0.38)},
	"valley": {"name": "Irmak vadisi", "grass": Color(0.33, 0.36, 0.17), "dirt": Color(0.34, 0.28, 0.2), "tree": Color(0.2, 0.3, 0.14),
		"sky_top": Color(0.26, 0.38, 0.58), "sky_horizon": Color(0.75, 0.68, 0.55), "ground_horizon": Color(0.36, 0.33, 0.26),
		"fog": Color(0.6, 0.6, 0.56), "fog_density": 0.012, "sun": Color(1.0, 0.82, 0.58), "sun_energy": 1.4, "sun_angle": Vector3(-22, -55, 0),
		"trees": ["poplar", "poplar", "bush", "oak_a", "dead_tree_b"], "tree_count": 12, "camp": "yurt", "rocks": 1.0, "horizon": Color(0.42, 0.42, 0.46)},
	"arid": {"name": "Kurak tepeler", "grass": Color(0.5, 0.42, 0.25), "dirt": Color(0.5, 0.4, 0.27), "tree": Color(0.32, 0.36, 0.18),
		"sky_top": Color(0.3, 0.45, 0.68), "sky_horizon": Color(0.85, 0.75, 0.58), "ground_horizon": Color(0.55, 0.45, 0.32),
		"fog": Color(0.8, 0.72, 0.58), "fog_density": 0.009, "sun": Color(1.0, 0.86, 0.62), "sun_energy": 1.6, "sun_angle": Vector3(-35, -40, 0),
		"trees": ["bush", "palm", "rock_big", "bush", "dead_tree_b"], "tree_count": 8, "camp": "tent", "rocks": 1.6, "horizon": Color(0.55, 0.46, 0.38)},
	"desert": {"name": "Çöl", "grass": Color(0.68, 0.56, 0.36), "dirt": Color(0.62, 0.5, 0.33), "tree": Color(0.3, 0.38, 0.16),
		"sky_top": Color(0.3, 0.48, 0.72), "sky_horizon": Color(0.9, 0.8, 0.62), "ground_horizon": Color(0.7, 0.58, 0.4),
		"fog": Color(0.88, 0.78, 0.6), "fog_density": 0.008, "sun": Color(1.0, 0.9, 0.7), "sun_energy": 1.7, "sun_angle": Vector3(-40, -35, 0),
		"trees": ["palm", "palm", "rock_big", "bush"], "tree_count": 6, "camp": "tent", "rocks": 1.4, "grass_scale": 0.25, "horizon": Color(0.72, 0.6, 0.45)},
	"canyon": {"name": "Kızıl kayalıklar", "grass": Color(0.55, 0.36, 0.25), "dirt": Color(0.55, 0.36, 0.25), "tree": Color(0.3, 0.36, 0.18),
		"sky_top": Color(0.3, 0.45, 0.68), "sky_horizon": Color(0.88, 0.72, 0.55), "ground_horizon": Color(0.6, 0.4, 0.3),
		"fog": Color(0.82, 0.66, 0.52), "fog_density": 0.009, "sun": Color(1.0, 0.82, 0.6), "sun_energy": 1.6, "sun_angle": Vector3(-38, -50, 0),
		"trees": ["rock_big", "rock_big", "bush", "palm"], "tree_count": 10, "camp": "tent", "rocks": 2.0, "grass_scale": 0.2, "horizon": Color(0.6, 0.35, 0.25)},
	"mountain": {"name": "Dağ geçidi", "grass": Color(0.3, 0.33, 0.2), "dirt": Color(0.33, 0.3, 0.26), "tree": Color(0.16, 0.24, 0.12),
		"sky_top": Color(0.24, 0.32, 0.45), "sky_horizon": Color(0.65, 0.62, 0.58), "ground_horizon": Color(0.3, 0.3, 0.3),
		"fog": Color(0.55, 0.56, 0.58), "fog_density": 0.017, "sun": Color(0.95, 0.85, 0.7), "sun_energy": 1.2, "sun_angle": Vector3(-24, -60, 0),
		"trees": ["pine_a", "rock_big", "pine_b", "rock_big", "dead_tree_a"], "tree_count": 14, "camp": "tent", "rocks": 2.0, "hills": 1.8, "horizon": Color(0.3, 0.3, 0.34)},
	"coast": {"name": "Sahil", "grass": Color(0.45, 0.42, 0.25), "dirt": Color(0.6, 0.52, 0.38), "tree": Color(0.25, 0.33, 0.15),
		"sky_top": Color(0.28, 0.45, 0.7), "sky_horizon": Color(0.8, 0.8, 0.75), "ground_horizon": Color(0.4, 0.45, 0.48),
		"fog": Color(0.72, 0.75, 0.75), "fog_density": 0.011, "sun": Color(1.0, 0.9, 0.72), "sun_energy": 1.55, "sun_angle": Vector3(-30, -40, 0),
		"trees": ["palm", "bush", "palm", "rock_big"], "tree_count": 8, "camp": "tent", "rocks": 1.2, "horizon": Color(0.4, 0.45, 0.5)},
	"snow": {"name": "Karlı ova", "grass": Color(0.78, 0.8, 0.82), "dirt": Color(0.42, 0.38, 0.35), "tree": Color(0.15, 0.22, 0.14),
		"sky_top": Color(0.42, 0.47, 0.55), "sky_horizon": Color(0.78, 0.78, 0.8), "ground_horizon": Color(0.65, 0.66, 0.7),
		"fog": Color(0.8, 0.82, 0.86), "fog_density": 0.018, "sun": Color(0.95, 0.92, 0.9), "sun_energy": 1.1, "sun_angle": Vector3(-14, -50, 0),
		"trees": ["pine_snow", "pine_snow", "dead_tree_a", "pine_snow"], "tree_count": 14, "camp": "tent", "rocks": 0.8, "grass_scale": 0.3, "snow": true, "horizon": Color(0.7, 0.72, 0.76)},
}

# ------------------------------------------------------------------ TAKTİKLER
## kind: ottoman_cannon (eski ŞAHİ TOP) | barrage (top/mancınık) | volley (ok/cirit/arbalet/tüfek salvosu)
##       | charge (atlı/piyade hücumu: straight / flank / crescent) | ambush (sahte geri çekilme / pusu)
##       | shield_wall (kalkan duvarı, savunma)
const TACTICS := {
	# --- Türkler
	"hilal": {"name": "HİLAL TAKTİĞİ", "kind": "charge", "pattern": "crescent", "mounted": true, "voice": "hilal",
		"desc": "Atlılar iki yandan hilal gibi dolanıp öndeki düşmanı kuşatır."},
	"atli_hucum": {"name": "TOPLU ATLI HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": true, "voice": "atli",
		"desc": "Arkadan gelen atlı birlikler yolu süpürür."},
	"ani_baskin": {"name": "ANİ SÜVARİ SALDIRISI", "kind": "charge", "pattern": "flank", "mounted": true, "voice": "baskin",
		"desc": "Yanlardan beklenmedik atlı baskın."},
	"sahte_ricat": {"name": "SAHTE GERİ ÇEKİLME", "kind": "ambush", "volley": "arrow", "voice": "ricat",
		"desc": "Geri çekilir gibi yapılır; peşine düşen düşman iki yandan oklarla vurulur."},
	"ok_yagmuru": {"name": "OK YAĞMURU", "kind": "volley", "projectile": "arrow", "count": 70, "voice": "ok",
		"desc": "Yüzlerce atlı okçu aynı anda ok bırakır."},
	"ok_yagmuru_selcuk": {"name": "TÜRKMEN OK YAĞMURU", "kind": "volley", "projectile": "arrow", "count": 70, "voice": "ok",
		"desc": "Türkmen okçuları düşmanın üstüne ok yağdırır."},
	"hilal_selcuk": {"name": "HİLAL TAKTİĞİ", "kind": "charge", "pattern": "crescent", "mounted": true, "voice": "hilal",
		"desc": "Malazgirt'teki gibi düşman ortadan çekilir, iki kanattan kuşatılır."},
	"gulam_hucumu": {"name": "GULAM HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": true, "heavy": true, "voice": "atli",
		"desc": "Sultanın ağır zırhlı muhafız süvarisi hücum eder."},
	"sahi_top": {"name": "ŞAHİ TOP", "kind": "ottoman_cannon", "voice": "topcu",
		"desc": "Osmanlı topçu bataryası art arda ateş eder (eski sürümdeki özel saldırı)."},
	"yeniceri_hucumu": {"name": "YENİÇERİ TÜFEK HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": false, "musket_charge": true, "voice": "yeniceri",
		"desc": "Tüfekli yeniçeriler davul eşliğinde ilerler, durup art arda yaylım ateşi açar."},
	"piyade_hucumu": {"name": "PİYADE HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": false, "voice": "piyade",
		"desc": "Azap piyadesi kalabalık bir hücumla düşmanı ezer."},
	# --- Araplar
	"kerr_ferr": {"name": "KERR VE FERR", "kind": "ambush", "volley": "javelin", "voice": "ricat",
		"desc": "Vur-kaç taktiği: geri çekil, dön ve ani saldırıyla vur."},
	"ok_yagmuru_arap": {"name": "OKÇU YAĞMURU", "kind": "volley", "projectile": "arrow", "count": 55, "voice": "ok",
		"desc": "Arap okçuları düşmanın üstüne ok yağdırır."},
	"atli_baskin_arap": {"name": "ATLI BASKIN", "kind": "charge", "pattern": "flank", "mounted": true, "voice": "baskin",
		"desc": "Çöl atlıları yanlardan baskın yapar."},
	"cifte_kusatma": {"name": "ÇİFTE KUŞATMA", "kind": "charge", "pattern": "crescent", "mounted": true, "voice": "hilal",
		"desc": "Halid bin Velid'in iki kanattan kuşatma taktiği."},
	"faris_hucumu": {"name": "FÂRİS HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": true, "voice": "atli",
		"desc": "Arap atlıları toplu hücuma kalkar."},
	"kalkan_duvari_arap": {"name": "KALKAN DUVARI", "kind": "shield_wall", "voice": "kalkan",
		"desc": "Piyade kalkanları kilitler; bir süre hasar almazsın, duvar düşmanı geri iter."},
	"tufek_salvosu_arap": {"name": "TÜFEK SALVOSU", "kind": "volley", "projectile": "musket", "count": 24, "voice": "salvo",
		"desc": "Tüfekçi hattı aynı anda ateş eder."},
	"topcu_arap": {"name": "TOPÇU ATIŞI", "kind": "barrage", "projectile": "cannon", "voice": "topcu",
		"desc": "Sahra topları düşman hattını döver."},
	# --- Fransızlar
	"galya_hucumu": {"name": "GALYA HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": false, "voice": "piyade",
		"desc": "Kabileler savaş naralarıyla düşmanın üstüne atılır."},
	"cirit_yagmuru_galya": {"name": "CİRİT YAĞMURU", "kind": "volley", "projectile": "javelin", "count": 30, "voice": "ok",
		"desc": "Savaşçılar aynı anda cirit fırlatır."},
	"orman_pususu_galya": {"name": "ORMAN PUSUSU", "kind": "ambush", "volley": "javelin", "voice": "ricat",
		"desc": "Ormana çekilip pusuya düşürme."},
	"sovalye_hucumu_fr": {"name": "ŞÖVALYE HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": true, "heavy": true, "voice": "atli",
		"desc": "Ağır zırhlı şövalyeler mızrak indirip hücum eder."},
	"arbalet_salvosu_fr": {"name": "ARBALET SALVOSU", "kind": "volley", "projectile": "bolt", "count": 40, "voice": "ok",
		"desc": "Arbaletçi hattı aynı anda atış yapar."},
	"mancinik_fr": {"name": "MANCINIK ATIŞI", "kind": "barrage", "projectile": "stone", "voice": "topcu",
		"desc": "Mancınıklar düşmanın üstüne büyük taşlar fırlatır."},
	"kolon_hucumu": {"name": "KOLON HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": false, "volley_first": true, "voice": "piyade",
		"desc": "Süngülü piyade kolonu davul eşliğinde hücum eder."},
	"topcu_fr": {"name": "TOPÇU ATIŞI", "kind": "barrage", "projectile": "cannon", "voice": "topcu",
		"desc": "Sahra topları düşman hattını döver."},
	"tufek_salvosu_fr": {"name": "TÜFEK SALVOSU", "kind": "volley", "projectile": "musket", "count": 26, "voice": "salvo",
		"desc": "Hat piyadesi aynı anda ateş eder."},
	"kurasiyer_hucumu_fr": {"name": "KÜRASİYER HÜCUMU", "kind": "charge", "pattern": "flank", "mounted": true, "heavy": true, "voice": "atli",
		"desc": "Göğüs zırhlı ağır süvari yandan hücum eder."},
	# --- İngilizler
	"kelt_hucumu": {"name": "KELT HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": false, "voice": "piyade",
		"desc": "Kabileler toplu halde hücuma kalkar."},
	"cirit_yagmuru_briton": {"name": "CİRİT YAĞMURU", "kind": "volley", "projectile": "javelin", "count": 30, "voice": "ok",
		"desc": "Savaşçılar aynı anda cirit fırlatır."},
	"briton_atlilari": {"name": "BRİTON ATLILARI", "kind": "charge", "pattern": "flank", "mounted": true, "voice": "atli",
		"desc": "Atlılar yanlardan baskın yapar."},
	"uzun_yay_yagmuru": {"name": "UZUN YAY YAĞMURU", "kind": "volley", "projectile": "arrow", "count": 90, "voice": "ok",
		"desc": "Crécy ve Agincourt'taki gibi gökyüzünü kaplayan ok yağmuru."},
	"kalkan_duvari_en": {"name": "KALKAN DUVARI", "kind": "shield_wall", "voice": "kalkan",
		"desc": "Hastings'teki gibi kalkanlar kilitlenir; hasar almazsın, duvar düşmanı geri iter."},
	"sovalye_hucumu_en": {"name": "ŞÖVALYE HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": true, "heavy": true, "voice": "atli",
		"desc": "Ağır zırhlı şövalyeler hücum eder."},
	"tufek_salvosu_en": {"name": "TÜFEK SALVOSU", "kind": "volley", "projectile": "musket", "count": 26, "voice": "salvo",
		"desc": "Kırmızı ceketliler sıra sıra ateş eder."},
	"topcu_en": {"name": "TOPÇU ATIŞI", "kind": "barrage", "projectile": "cannon", "voice": "topcu",
		"desc": "Sahra topları düşman hattını döver."},
	"suvari_hucumu_en": {"name": "SÜVARİ HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": true, "voice": "atli",
		"desc": "Dragonlar kılıç çekip hücum eder."},
	"kare_duzeni": {"name": "KARE DÜZENİ", "kind": "shield_wall", "voice": "kalkan",
		"desc": "Piyade kare düzen alır; süngüler düşmanı geri iter."},
	# --- İtalyanlar
	"pilum_yagmuru": {"name": "PİLUM YAĞMURU", "kind": "volley", "projectile": "javelin", "count": 36, "voice": "ok",
		"desc": "Lejyonerler aynı anda pilum fırlatır."},
	"testudo": {"name": "KAPLUMBAĞA (TESTUDO)", "kind": "shield_wall", "voice": "kalkan",
		"desc": "Kalkanlar her yönü kapatır; hasar almazsın."},
	"lejyon_hucumu": {"name": "LEJYON HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": false, "voice": "piyade",
		"desc": "Lejyonlar düzenli hatlarla ileri atılır."},
	"onager": {"name": "ONAGER ATIŞI", "kind": "barrage", "projectile": "stone", "voice": "topcu",
		"desc": "Roma mancınıkları taş yağdırır."},
	"ceneviz_arbaleti": {"name": "CENEVİZ ARBALETİ", "kind": "volley", "projectile": "bolt", "count": 40, "voice": "ok",
		"desc": "Cenevizli arbaletçiler aynı anda atış yapar."},
	"condottieri_hucumu": {"name": "CONDOTTIERI HÜCUMU", "kind": "charge", "pattern": "flank", "mounted": true, "heavy": true, "voice": "atli",
		"desc": "Paralı ağır süvari yandan hücum eder."},
	"mancinik_it": {"name": "MANCINIK ATIŞI", "kind": "barrage", "projectile": "stone", "voice": "topcu",
		"desc": "Mancınıklar büyük taşlar fırlatır."},
	"arkebuz_salvosu": {"name": "ARKEBÜZ SALVOSU", "kind": "volley", "projectile": "musket", "count": 24, "voice": "salvo",
		"desc": "Arkebüzcüler aynı anda ateş eder."},
	"topcu_it": {"name": "TOPÇU ATIŞI", "kind": "barrage", "projectile": "cannon", "voice": "topcu",
		"desc": "Toplar düşman hattını döver."},
	"mizrak_duvari": {"name": "MIZRAK DUVARI", "kind": "shield_wall", "voice": "kalkan",
		"desc": "Uzun mızraklılar duvar örer; düşman geçemez."},
	# --- Almanlar
	"orman_pususu": {"name": "ORMAN PUSUSU", "kind": "ambush", "volley": "javelin", "voice": "ricat",
		"desc": "Teutoburg'daki gibi ormandan ani pusu."},
	"cermen_hucumu": {"name": "CERMEN HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": false, "voice": "piyade",
		"desc": "Kabileler kama düzeninde hücum eder."},
	"kalkan_duvari_de": {"name": "KALKAN DUVARI", "kind": "shield_wall", "voice": "kalkan",
		"desc": "Kalkanlar kilitlenir; hasar almazsın."},
	"cirit_yagmuru_de": {"name": "CİRİT YAĞMURU", "kind": "volley", "projectile": "javelin", "count": 30, "voice": "ok",
		"desc": "Savaşçılar aynı anda cirit fırlatır."},
	"sovalye_hucumu_de": {"name": "ŞÖVALYE HÜCUMU", "kind": "charge", "pattern": "straight", "mounted": true, "heavy": true, "voice": "atli",
		"desc": "Ağır zırhlı şövalyeler hücum eder."},
	"arbalet_salvosu_de": {"name": "ARBALET SALVOSU", "kind": "volley", "projectile": "bolt", "count": 40, "voice": "ok",
		"desc": "Arbaletçi hattı aynı anda atış yapar."},
	"mancinik_de": {"name": "MANCINIK ATIŞI", "kind": "barrage", "projectile": "stone", "voice": "topcu",
		"desc": "Mancınıklar büyük taşlar fırlatır."},
	"prusya_salvosu": {"name": "PRUSYA SALVOSU", "kind": "volley", "projectile": "musket", "count": 28, "voice": "salvo",
		"desc": "Dakikada beş atış yapan Prusya piyadesi."},
	"topcu_de": {"name": "TOPÇU ATIŞI", "kind": "barrage", "projectile": "cannon", "voice": "topcu",
		"desc": "Toplar düşman hattını döver."},
	"kurasiyer_hucumu_de": {"name": "KÜRASİYER HÜCUMU", "kind": "charge", "pattern": "flank", "mounted": true, "heavy": true, "voice": "atli",
		"desc": "Ağır süvari yandan hücum eder."},
	"egik_duzen": {"name": "EĞİK DÜZEN", "kind": "charge", "pattern": "crescent", "mounted": false, "volley_first": true, "voice": "piyade",
		"desc": "Büyük Friedrich'in taktiği: düşman kanadına yoğun piyade hücumu."},
}

# ------------------------------------------------------------------ ÇALIŞMA ZAMANI
var _enemy_cache: Dictionary = {}


func get_era(id: String) -> Dictionary:
	return ERAS.get(id, {})


func get_civ(id: String) -> Dictionary:
	return CIVS.get(id, {})


func civ_of(era_id: String) -> String:
	return str(get_era(era_id).get("civ", "turks"))


func chapters(era_id: String) -> Array:
	return get_era(era_id).get("chapters", [])


func get_chapter(era_id: String, chapter_id: String) -> Dictionary:
	for c in chapters(era_id):
		if c.id == chapter_id:
			return c
	var all := chapters(era_id)
	return all[0] if all.size() > 0 else {}


func get_tactic(id: String) -> Dictionary:
	return TACTICS.get(id, {})


## Dönemin birlikleri (rütbeleri). Osmanlı için eski RankDatabase kullanılır.
func units(era_id: String) -> Array:
	if era_id == "ottoman":
		return RankDatabase.RANKS
	return UNITS.get(era_id, RankDatabase.RANKS)


func get_biome(id: String) -> Dictionary:
	return BIOMES.get(id, BIOMES["meadow"])


## Haritanın ışık/renk ayarları: dönem + bölüm biyomu birleşik.
## Osmanlı Mohaç bölümü eski sürümle birebir aynıdır.
func environment_for(era_id: String, chapter: Dictionary) -> Dictionary:
	var era := get_era(era_id).duplicate()
	var biome_id: String = str(chapter.get("biome", "meadow"))
	if era_id == "ottoman" and chapter.get("id", "mohac") == "mohac":
		era["biome"] = "meadow"
		era["biome_data"] = get_biome("meadow")
		return era
	var b := get_biome(biome_id)
	era["sun_color"] = b.sun
	era["sun_energy"] = b.sun_energy
	era["sun_angle"] = b.sun_angle
	era["sky_top"] = b.sky_top
	era["sky_horizon"] = b.sky_horizon
	era["ground_horizon"] = b.ground_horizon
	era["fog_color"] = b.fog
	era["fog_density"] = b.fog_density
	era["grass_color"] = b.grass
	era["dirt_color"] = b.dirt
	era["tree_color"] = b.tree
	era["biome"] = biome_id
	era["biome_data"] = b
	return era


## Bölümün düşman türleri (spawner bunlardan seçer).
func enemy_types_for(faction_id: String) -> Array:
	var f: Dictionary = FACTIONS.get(faction_id, FACTIONS["landsknecht"])
	if f.get("legacy", false):
		return ENEMY_TYPES.keys()
	var out: Array = []
	for role in ["levy", "infantry", "veteran", "archer", "heavy", "cavalry", "officer"]:
		if role == "cavalry" and not f.get("cavalry", false):
			continue
		out.append("%s/%s" % [faction_id, role])
	return out


func faction_name(faction_id: String) -> String:
	return str(FACTIONS.get(faction_id, {}).get("name", ""))


func get_enemy_type(id: String) -> Dictionary:
	if ENEMY_TYPES.has(id):
		return ENEMY_TYPES[id]
	if _enemy_cache.has(id):
		return _enemy_cache[id]
	var parts := id.split("/")
	if parts.size() != 2 or not FACTIONS.has(parts[0]) or not ROLES.has(parts[1]):
		return ENEMY_TYPES["piyade"]
	var f: Dictionary = FACTIONS[parts[0]]
	var r: Dictionary = ROLES[parts[1]].duplicate()
	r["outfit"] = "%s:%d" % [f.kit, int(r.tier)]
	r["faction"] = parts[0]
	r["role"] = parts[1]
	if parts[1] == "archer":
		r["ranged"] = f.get("ranged", "bow")
		r["name"] = {"bow": "Okçu", "crossbow": "Arbaletçi", "musket": "Tüfekçi", "javelin": "Ciritçi"}.get(r.ranged, "Okçu")
	if parts[1] == "cavalry":
		r["mounted"] = true
	_enemy_cache[id] = r
	return r


# ------------------------------------------------------------------ KİLİTLER
## Normal oyunda: Türklerin üç çağı da açık. Diğer medeniyetlerde İlk Çağ açık,
## Orta Çağ İlk Çağ'ın 1. bölümü kazanılınca, Yeni Çağ Orta Çağ'ın 1. bölümü
## kazanılınca açılır. Deneme modunda her şey açıktır.
func is_unlocked(id: String) -> bool:
	var era := get_era(id)
	if era.is_empty():
		return false
	if GameState.trial_mode:
		return true
	if id in GameState.unlocked_eras:
		return true
	var civ := str(era.get("civ", ""))
	var age := int(era.get("age", 0))
	if civ == "turks" or age == 0:
		return true
	var prev: String = CIVS[civ].eras[age - 1]
	return GameState.chapters_done(prev) > 0


func unlock_hint(id: String) -> String:
	var era := get_era(id)
	var age := int(era.get("age", 0))
	if age == 0:
		return ""
	var prev: String = CIVS[str(era.civ)].eras[age - 1]
	return tr("%s döneminin ilk bölümünü kazan") % tr(get_era(prev).name)


func is_chapter_unlocked(era_id: String, index: int) -> bool:
	if not is_unlocked(era_id):
		return false
	if GameState.trial_mode or index == 0:
		return true
	var ch := chapters(era_id)
	if index >= ch.size():
		return false
	return GameState.is_chapter_done(era_id, ch[index - 1].id)


## Taktik açık mı? Normal oyunda rütbe yükseldikçe yeni taktikler açılır.
func tactic_unlocked(era_id: String, index: int) -> bool:
	if GameState.trial_mode:
		return true
	return index <= GameState.era_rank(era_id)

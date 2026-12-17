class_name WeaponDatabase
extends RefCounted
## Bütün silahların değerleri. Silahlar üç gruba ayrılır:
##   "melee"  = yakın dövüş (kılıç, pala, teber, topuz, mızrak, balta)
##   "gun"    = uzak menzil (yay, arbalet, tüfek, pilum)
##   "pistol" = yardımcı (cirit, fırlatma baltası, tabanca)
## Osmanlı silahları (WEAPONS) eski sürümdeki gibidir. Diğer dönemlerin silahları
## EXTRA listesinden, ARCHETYPES şablonlarıyla üretilir.
## Oyuncu her gruptan birini kuşanır; oyunda SİLAH düğmesi bunlar arasında geçer.
## İsimler Osmanlı ordusunda kullanılmış gerçek silah türlerinden alınmıştır.
## Not: Tarihî tüfekler tek atımlıktı; oyun akıcı olsun diye "fişek" sayısı şarjör gibi çalışır.

const CATEGORY_NAMES := {"melee": "Yakın Dövüş", "gun": "Uzak Menzil (Yay, Arbalet, Tüfek)", "pistol": "Yardımcı (Cirit, Balta, Tabanca)"}
const CATEGORY_ORDER := ["melee", "gun", "pistol"]

const WEAPONS := {
	# ------------------------------------------------------------ YAKIN DÖVÜŞ
	"yeniceri_kilici": {
		"name": "Yatağan", "desc": "Yeniçerinin ünlü kısa, öne kıvrık kılıcı.",
		"category": "melee", "era": "ottoman", "model": "sword", "melee": true,
		"damage": 80.0, "fire_interval": 0.48, "magazine": 0, "reload_time": 1.0,
		"range": 3.0, "arc_deg": 60.0, "cleave": 2, "armor_pierce": 0.0,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 0, "max_level": 5, "base_upgrade_cost": 130,
	},
	"kargi": {
		"name": "Kargı", "desc": "Uzun savaş mızrağı: düşmana herkesten önce ulaşır.",
		"category": "melee", "era": "ottoman", "model": "kargi", "melee": true,
		"damage": 90.0, "fire_interval": 0.6, "magazine": 0, "reload_time": 1.0,
		"range": 4.3, "arc_deg": 35.0, "cleave": 2, "armor_pierce": 0.2,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 450, "max_level": 5, "base_upgrade_cost": 150,
	},
	"gurz": {
		"name": "Gürz", "desc": "Yuvarlak başlı ağır demir gürz. Zırhlıya karşı etkili.",
		"category": "melee", "era": "ottoman", "model": "gurz", "melee": true,
		"damage": 125.0, "fire_interval": 0.62, "magazine": 0, "reload_time": 1.0,
		"range": 2.9, "arc_deg": 55.0, "cleave": 1, "armor_pierce": 0.7,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 950, "max_level": 5, "base_upgrade_cost": 200,
	},
	"pala": {
		"name": "Pala", "desc": "Geniş ve ağır ağızlı, güçlü kesişli Osmanlı palası.",
		"category": "melee", "era": "ottoman", "model": "pala", "melee": true,
		"damage": 115.0, "fire_interval": 0.55, "magazine": 0, "reload_time": 1.0,
		"range": 3.1, "arc_deg": 65.0, "cleave": 2, "armor_pierce": 0.15,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 600, "max_level": 5, "base_upgrade_cost": 180,
	},
	"teber": {
		"name": "Teber", "desc": "Uzun saplı Osmanlı savaş baltası. Yavaş ama 3 düşmanı birden biçer.",
		"category": "melee", "era": "ottoman", "model": "teber", "melee": true,
		"damage": 150.0, "fire_interval": 0.8, "magazine": 0, "reload_time": 1.0,
		"range": 3.5, "arc_deg": 75.0, "cleave": 3, "armor_pierce": 0.3,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 1200, "max_level": 5, "base_upgrade_cost": 240,
	},
	"sesper": {
		"name": "Şeşper Topuz", "desc": "Altı kanatlı demir topuz. Zırhı ezer geçer.",
		"category": "melee", "era": "ottoman", "model": "sesper", "melee": true,
		"damage": 135.0, "fire_interval": 0.65, "magazine": 0, "reload_time": 1.0,
		"range": 2.9, "arc_deg": 55.0, "cleave": 1, "armor_pierce": 1.0,
		"spread_deg": 0.0, "recoil": 0.0, "sound": "sword_swing",
		"price": 1800, "max_level": 5, "base_upgrade_cost": 300,
	},
	# ------------------------------------------------------------ OK VE TÜFEKLER
	"turk_yayi": {
		"name": "Türk Yayı (Ok)", "desc": "Kemikli Türk yayı: sessiz, seri ve uzun menzilli.",
		"category": "gun", "era": "ottoman", "model": "bow", "projectile": "arrow",
		"damage": 62.0, "fire_interval": 0.38, "magazine": 12, "reload_time": 1.6,
		"range": 110.0, "spread_deg": 0.4, "recoil": 0.2, "sound": "bow_shot",
		"price": 500, "max_level": 5, "base_upgrade_cost": 140,
	},
	"yeniceri_tufegi": {
		"name": "Yeniçeri Tüfeği", "desc": "Fitilli, uzun namlulu standart yeniçeri tüfeği.",
		"category": "gun", "era": "ottoman", "model": "musket", "variant": 0,
		"damage": 75.0, "fire_interval": 0.55, "magazine": 5, "reload_time": 2.0,
		"range": 95.0, "spread_deg": 0.6, "recoil": 1.0, "sound": "matchlock_shot",
		"price": 0, "max_level": 5, "base_upgrade_cost": 150,
	},
	"cakmakli": {
		"name": "Çakmaklı Tüfek", "desc": "Çakmak taşlı yeni mekanizma: daha hızlı doldurulur.",
		"category": "gun", "era": "ottoman", "model": "musket", "variant": 1,
		"damage": 85.0, "fire_interval": 0.45, "magazine": 6, "reload_time": 1.4,
		"range": 100.0, "spread_deg": 0.5, "recoil": 1.0, "sound": "flintlock_shot",
		"price": 900, "max_level": 5, "base_upgrade_cost": 200,
	},
	"seshane": {
		"name": "Şeşhane Tüfeği", "desc": "Yivli namlu: çok isabetli, uzaktan bile ağır vurur.",
		"category": "gun", "era": "ottoman", "model": "musket", "variant": 2,
		"damage": 120.0, "fire_interval": 0.7, "magazine": 4, "reload_time": 2.2,
		"range": 140.0, "spread_deg": 0.15, "recoil": 1.3, "sound": "rifle_shot",
		"price": 1600, "max_level": 5, "base_upgrade_cost": 280,
	},
	# ------------------------------------------------------------ TABANCALAR
	"yeniceri_tabancasi": {
		"name": "Kubur Tabanca", "desc": "Belde kuburda taşınan kısa tabanca.",
		"category": "pistol", "era": "ottoman", "model": "pistol", "variant": 0,
		"damage": 42.0, "fire_interval": 0.3, "magazine": 6, "reload_time": 1.5,
		"range": 60.0, "spread_deg": 1.4, "recoil": 0.6, "sound": "pistol_shot",
		"price": 0, "max_level": 5, "base_upgrade_cost": 120,
	},
	"cifte_kubur": {
		"name": "Çifte Kubur", "desc": "İki namlulu tabanca: art arda hızlı atış.",
		"category": "pistol", "era": "ottoman", "model": "pistol", "variant": 1,
		"damage": 50.0, "fire_interval": 0.18, "magazine": 8, "reload_time": 1.6,
		"range": 60.0, "spread_deg": 1.6, "recoil": 0.7, "sound": "pistol_shot2",
		"price": 700, "max_level": 5, "base_upgrade_cost": 160,
	},
	"gumus_kakmali": {
		"name": "Gümüş Kakmalı Tabanca", "desc": "Saray ustalarının işlediği isabetli tabanca.",
		"category": "pistol", "era": "ottoman", "model": "pistol", "variant": 2,
		"damage": 70.0, "fire_interval": 0.28, "magazine": 7, "reload_time": 1.3,
		"range": 75.0, "spread_deg": 0.8, "recoil": 0.7, "sound": "pistol_shot2",
		"price": 1300, "max_level": 5, "base_upgrade_cost": 220,
	},
}


## Silah şablonları (yeni dönemler için).
const ARCHETYPES := {
	"a_sword": {"category": "melee", "model": "longsword", "melee": true, "damage": 85.0, "fire_interval": 0.5, "range": 3.0, "arc_deg": 60.0, "cleave": 2, "armor_pierce": 0.05, "base_upgrade_cost": 140},
	"a_saber": {"category": "melee", "model": "sword", "melee": true, "damage": 82.0, "fire_interval": 0.45, "range": 3.0, "arc_deg": 65.0, "cleave": 2, "armor_pierce": 0.0, "base_upgrade_cost": 130},
	"a_gladius": {"category": "melee", "model": "gladius", "melee": true, "damage": 78.0, "fire_interval": 0.38, "range": 2.6, "arc_deg": 50.0, "cleave": 2, "armor_pierce": 0.15, "base_upgrade_cost": 130},
	"a_spear": {"category": "melee", "model": "kargi", "melee": true, "damage": 90.0, "fire_interval": 0.6, "range": 4.3, "arc_deg": 35.0, "cleave": 2, "armor_pierce": 0.2, "base_upgrade_cost": 150},
	"a_axe": {"category": "melee", "model": "axe", "melee": true, "damage": 110.0, "fire_interval": 0.62, "range": 2.9, "arc_deg": 60.0, "cleave": 2, "armor_pierce": 0.35, "base_upgrade_cost": 180},
	"a_mace": {"category": "melee", "model": "gurz", "melee": true, "damage": 120.0, "fire_interval": 0.62, "range": 2.9, "arc_deg": 55.0, "cleave": 1, "armor_pierce": 0.7, "base_upgrade_cost": 200},
	"a_halberd": {"category": "melee", "model": "teber", "melee": true, "damage": 145.0, "fire_interval": 0.8, "range": 3.5, "arc_deg": 75.0, "cleave": 3, "armor_pierce": 0.3, "base_upgrade_cost": 240},
	"a_greatsword": {"category": "melee", "model": "greatsword", "melee": true, "damage": 140.0, "fire_interval": 0.75, "range": 3.4, "arc_deg": 80.0, "cleave": 3, "armor_pierce": 0.2, "base_upgrade_cost": 260},
	"a_bow": {"category": "gun", "model": "bow", "projectile": "arrow", "damage": 60.0, "fire_interval": 0.38, "magazine": 12, "reload_time": 1.6, "range": 110.0, "spread_deg": 0.4, "recoil": 0.2, "sound": "bow_shot", "base_upgrade_cost": 140},
	"a_compbow": {"category": "gun", "model": "bow", "projectile": "arrow", "damage": 70.0, "fire_interval": 0.34, "magazine": 14, "reload_time": 1.4, "range": 120.0, "spread_deg": 0.35, "recoil": 0.2, "sound": "bow_shot", "base_upgrade_cost": 180},
	"a_longbow": {"category": "gun", "model": "longbow", "projectile": "arrow", "damage": 88.0, "fire_interval": 0.5, "magazine": 10, "reload_time": 1.7, "range": 140.0, "spread_deg": 0.3, "recoil": 0.25, "armor_pierce": 0.3, "sound": "bow_shot", "base_upgrade_cost": 180},
	"a_crossbow": {"category": "gun", "model": "crossbow", "projectile": "bolt", "damage": 125.0, "fire_interval": 0.4, "magazine": 1, "reload_time": 1.15, "range": 120.0, "spread_deg": 0.2, "recoil": 0.45, "armor_pierce": 0.6, "sound": "crossbow_shot", "base_upgrade_cost": 200},
	"a_matchlock": {"category": "gun", "model": "musket", "variant": 0, "damage": 80.0, "fire_interval": 0.55, "magazine": 5, "reload_time": 2.0, "range": 95.0, "spread_deg": 0.6, "recoil": 1.0, "sound": "matchlock_shot", "base_upgrade_cost": 150},
	"a_flintlock": {"category": "gun", "model": "musket", "variant": 1, "damage": 88.0, "fire_interval": 0.45, "magazine": 6, "reload_time": 1.5, "range": 100.0, "spread_deg": 0.5, "recoil": 1.0, "sound": "flintlock_shot", "base_upgrade_cost": 200},
	"a_rifle": {"category": "gun", "model": "musket", "variant": 2, "damage": 120.0, "fire_interval": 0.7, "magazine": 4, "reload_time": 2.2, "range": 140.0, "spread_deg": 0.15, "recoil": 1.3, "sound": "rifle_shot", "base_upgrade_cost": 280},
	"a_javelin": {"category": "pistol", "model": "javelin", "projectile": "javelin", "damage": 110.0, "fire_interval": 0.6, "magazine": 3, "reload_time": 1.3, "range": 48.0, "spread_deg": 0.5, "recoil": 0.3, "armor_pierce": 0.4, "sound": "javelin_throw", "base_upgrade_cost": 140},
	"a_throwaxe": {"category": "pistol", "model": "throwaxe", "projectile": "axe", "damage": 100.0, "fire_interval": 0.55, "magazine": 2, "reload_time": 1.1, "range": 36.0, "spread_deg": 0.6, "recoil": 0.3, "armor_pierce": 0.35, "sound": "javelin_throw", "base_upgrade_cost": 140},
	"a_pistol": {"category": "pistol", "model": "pistol", "variant": 0, "damage": 45.0, "fire_interval": 0.3, "magazine": 6, "reload_time": 1.5, "range": 60.0, "spread_deg": 1.4, "recoil": 0.6, "sound": "pistol_shot", "base_upgrade_cost": 120},
	"a_pistol2": {"category": "pistol", "model": "pistol", "variant": 2, "damage": 66.0, "fire_interval": 0.28, "magazine": 7, "reload_time": 1.3, "range": 75.0, "spread_deg": 0.8, "recoil": 0.7, "sound": "pistol_shot2", "base_upgrade_cost": 200},
}

## [kimlik, ad, açıklama, dönem, şablon, fiyat, (isteğe bağlı değişiklikler)]
const EXTRA := [
	# Orta Asya Türkleri
	["ta_kilic", "Göktürk Kılıcı", "Hafif kavisli, tek ağızlı bozkır kılıcı.", "turk_ancient", "a_saber", 0],
	["ta_mizrak", "Süngü (Mızrak)", "Atlı ve yaya kullanılan uzun mızrak.", "turk_ancient", "a_spear", 450],
	["ta_balta", "Savaş Baltası", "Ağır demir balta; zırhı yarar.", "turk_ancient", "a_axe", 700],
	["ta_yay", "Hun Yayı", "Kemik destekli asimetrik Hun yayı.", "turk_ancient", "a_bow", 0],
	["ta_kompozit", "Göktürk Kompozit Yayı", "Boynuz ve sinirle güçlendirilmiş, uzun menzilli yay.", "turk_ancient", "a_compbow", 900],
	["ta_cirit", "Cirit", "Elle fırlatılan kısa mızrak.", "turk_ancient", "a_javelin", 0],
	# Selçuklular
	["tm_kilic", "Selçuklu Kılıcı", "Kavisli Selçuklu kılıcı.", "turk_medieval", "a_saber", 0],
	["tm_kargi", "Kargı", "Uzun süvari mızrağı.", "turk_medieval", "a_spear", 450],
	["tm_gurz", "Selçuklu Gürzü", "Zırhlı şövalyelere karşı ağır gürz.", "turk_medieval", "a_mace", 650],
	["tm_teber", "Teber", "Uzun saplı savaş baltası.", "turk_medieval", "a_halberd", 1100],
	["tm_yay", "Türkmen Yayı", "Türkmen atlı okçularının yayı.", "turk_medieval", "a_bow", 0],
	["tm_kompozit", "Selçuklu Kompozit Yayı", "Usta yay yapımcılarının eseri.", "turk_medieval", "a_compbow", 900],
	["tm_cirit", "Cirit", "Elle fırlatılan kısa mızrak.", "turk_medieval", "a_javelin", 0],
	# Eski Arap kabileleri
	["aa_seyf", "Seyf (Kılıç)", "Düz, iki ağızlı Arap kılıcı.", "arab_ancient", "a_sword", 0],
	["aa_rumh", "Rumh (Mızrak)", "Uzun Arap mızrağı.", "arab_ancient", "a_spear", 450],
	["aa_tabar", "Tabar (Balta)", "Savaş baltası.", "arab_ancient", "a_axe", 700],
	["aa_yay", "Arap Yayı", "Çöl okçularının yayı.", "arab_ancient", "a_bow", 0],
	["aa_harbe", "Harbe", "Fırlatma mızrağı.", "arab_ancient", "a_javelin", 0],
	# Emevî ve Abbâsî
	["am_seyf", "Seyf", "Düz, iki ağızlı kılıç.", "arab_medieval", "a_sword", 0],
	["am_rumh", "Rumh (Mızrak)", "Fâris mızrağı.", "arab_medieval", "a_spear", 450],
	["am_amud", "Amûd (Gürz)", "Demir başlı gürz.", "arab_medieval", "a_mace", 650],
	["am_dimask", "Dımaşk Kılıcı", "Ünlü Şam çeliğinden kılıç.", "arab_medieval", "a_saber", 950, {"damage": 100.0}],
	["am_yay", "Arap Yayı", "Kompozit Arap yayı.", "arab_medieval", "a_bow", 0],
	["am_kompozit", "Memlûk Kompozit Yayı", "Memlûk okçularının güçlü yayı.", "arab_medieval", "a_compbow", 950],
	["am_cirit", "Cirit", "Fırlatma mızrağı.", "arab_medieval", "a_javelin", 0],
	# Sa'dî Fas
	["ar_nimcha", "Nimcha (Fas Kılıcı)", "Kuzey Afrika'nın kavisli kılıcı.", "arab_modern", "a_saber", 0],
	["ar_mizrak", "Mızrak", "Süvari mızrağı.", "arab_modern", "a_spear", 450],
	["ar_moukahla", "Moukahla (Fitilli Tüfek)", "Uzun namlulu Fas tüfeği.", "arab_modern", "a_matchlock", 0],
	["ar_cakmakli", "Çakmaklı Moukahla", "Çakmak taşlı, hızlı dolan tüfek.", "arab_modern", "a_flintlock", 900],
	["ar_tabanca", "Tabanca", "Kısa namlulu tabanca.", "arab_modern", "a_pistol", 0],
	["ar_tabanca2", "Gümüş İşlemeli Tabanca", "İsabetli, süslü tabanca.", "arab_modern", "a_pistol2", 1200],
	# Galyalılar
	["fa_kilic", "Galya Uzun Kılıcı", "Demir uzun kılıç.", "fr_ancient", "a_sword", 0],
	["fa_lancea", "Lancea (Mızrak)", "Kelt mızrağı.", "fr_ancient", "a_spear", 450],
	["fa_balta", "Balta", "Savaş baltası.", "fr_ancient", "a_axe", 700],
	["fa_yay", "Av Yayı", "Basit tahta yay.", "fr_ancient", "a_bow", 0],
	["fa_gaesum", "Gaesum (Cirit)", "Galyalıların ağır demir ciridi.", "fr_ancient", "a_javelin", 0],
	# Fransa Krallığı
	["fm_kilic", "Şövalye Kılıcı", "Haç balçaklı düz kılıç.", "fr_medieval", "a_sword", 0],
	["fm_topuz", "Topuz", "Zırh kıran demir topuz.", "fr_medieval", "a_mace", 650],
	["fm_teber", "Hallebarde (Teber)", "Uzun saplı balta-mızrak.", "fr_medieval", "a_halberd", 1100],
	["fm_iki_el", "İki Elli Kılıç", "Uzun ve ağır savaş kılıcı.", "fr_medieval", "a_greatsword", 1700],
	["fm_arbalet", "Arbalet", "Zırhı delen ağır arbalet.", "fr_medieval", "a_crossbow", 0],
	["fm_yay", "Yay", "Savaş yayı.", "fr_medieval", "a_bow", 500],
	["fm_francisca", "Francisca (Fırlatma Baltası)", "Frankların ünlü fırlatma baltası.", "fr_medieval", "a_throwaxe", 0],
	# Fransız Ordusu
	["fn_kilic", "Briquet (Piyade Kılıcı)", "Kısa, kavisli piyade kılıcı.", "fr_modern", "a_saber", 0],
	["fn_suvari", "Kürasiyer Kılıcı", "Uzun, düz süvari kılıcı.", "fr_modern", "a_sword", 700, {"damage": 95.0}],
	["fn_charleville", "Charleville Tüfeği", "Fransız ordusunun çakmaklı tüfeği.", "fr_modern", "a_flintlock", 0],
	["fn_karabina", "Yivli Karabina", "Uzaktan isabetli yivli tüfek.", "fr_modern", "a_rifle", 1500],
	["fn_tabanca", "Çakmaklı Tabanca", "Süvari tabancası.", "fr_modern", "a_pistol", 0],
	["fn_tabanca2", "An IX Tabancası", "İsabetli subay tabancası.", "fr_modern", "a_pistol2", 1100],
	# Britonlar
	["ea_kilic", "Kelt Kılıcı", "Demir kılıç.", "en_ancient", "a_sword", 0],
	["ea_mizrak", "Mızrak", "Kelt mızrağı.", "en_ancient", "a_spear", 450],
	["ea_balta", "Balta", "Savaş baltası.", "en_ancient", "a_axe", 700],
	["ea_yay", "Av Yayı", "Basit tahta yay.", "en_ancient", "a_bow", 0],
	["ea_cirit", "Cirit", "Fırlatma mızrağı.", "en_ancient", "a_javelin", 0],
	# İngiltere Krallığı
	["em_kilic", "Uzun Kılıç", "Haç balçaklı kılıç.", "en_medieval", "a_sword", 0],
	["em_balta", "Dane Baltası", "Uzun saplı iki elli balta.", "en_medieval", "a_axe", 650, {"damage": 125.0}],
	["em_bill", "Bill (Teber)", "İngiliz piyadesinin teberi.", "en_medieval", "a_halberd", 1100],
	["em_iki_el", "İki Elli Kılıç", "Uzun ve ağır savaş kılıcı.", "en_medieval", "a_greatsword", 1700],
	["em_longbow", "Uzun Yay (Longbow)", "Porsuk ağacından ünlü İngiliz uzun yayı.", "en_medieval", "a_longbow", 0],
	["em_arbalet", "Arbalet", "Ağır arbalet.", "en_medieval", "a_crossbow", 800],
	["em_balta_at", "Fırlatma Baltası", "Kısa saplı balta.", "en_medieval", "a_throwaxe", 0],
	# Britanya Ordusu
	["en_kilic", "Piyade Kılıcı", "Subay ve çavuş kılıcı.", "en_modern", "a_saber", 0],
	["en_suvari", "Ağır Süvari Kılıcı", "Dragonların düz kılıcı.", "en_modern", "a_sword", 700, {"damage": 95.0}],
	["en_brownbess", "Brown Bess Tüfeği", "Britanya'nın ünlü çakmaklı tüfeği.", "en_modern", "a_flintlock", 0],
	["en_baker", "Baker Tüfeği", "Yivli nişancı tüfeği.", "en_modern", "a_rifle", 1500],
	["en_tabanca", "Tower Tabancası", "Çakmaklı tabanca.", "en_modern", "a_pistol", 0],
	["en_tabanca2", "Süvari Tabancası", "İsabetli tabanca.", "en_modern", "a_pistol2", 1100],
	# Roma
	["ia_gladius", "Gladius", "Lejyonerin kısa ve sivri kılıcı.", "it_ancient", "a_gladius", 0],
	["ia_hasta", "Hasta (Mızrak)", "Roma mızrağı.", "it_ancient", "a_spear", 450],
	["ia_spatha", "Spatha", "Uzun Roma kılıcı.", "it_ancient", "a_sword", 800],
	["ia_pilum", "Pilum", "Kalkanlara saplanan ağır Roma ciridi.", "it_ancient", "a_javelin", 0, {"category": "gun", "magazine": 4, "damage": 120.0}],
	["ia_yay", "Roma Kompozit Yayı", "Yardımcı okçuların yayı.", "it_ancient", "a_compbow", 900],
	["ia_plumbata", "Plumbata", "Kurşun ağırlıklı fırlatma dartı.", "it_ancient", "a_javelin", 0, {"damage": 75.0, "magazine": 5, "range": 40.0}],
	# İtalyan şehir devletleri
	["im_kilic", "Uzun Kılıç", "Haç balçaklı kılıç.", "it_medieval", "a_sword", 0],
	["im_topuz", "Topuz", "Demir topuz.", "it_medieval", "a_mace", 650],
	["im_teber", "Roncone (Teber)", "İtalyan teberi.", "it_medieval", "a_halberd", 1100],
	["im_arbalet", "Ceneviz Arbaleti", "Avrupa'nın en ünlü arbaleti.", "it_medieval", "a_crossbow", 0, {"reload_time": 1.0}],
	["im_yay", "Yay", "Savaş yayı.", "it_medieval", "a_bow", 500],
	["im_cirit", "Cirit", "Fırlatma mızrağı.", "it_medieval", "a_javelin", 0],
	# İtalyan orduları
	["in_kilic", "Spada da Lato", "İtalyan yan kılıcı.", "it_modern", "a_sword", 0],
	["in_arkebuz", "Arkebüz", "Fitilli ilk tüfekler.", "it_modern", "a_matchlock", 0],
	["in_tufek", "Çakmaklı Tüfek", "Çakmak taşlı tüfek.", "it_modern", "a_flintlock", 900],
	["in_karabina", "Bersagliere Karabinası", "Yivli nişancı tüfeği.", "it_modern", "a_rifle", 1500],
	["in_tabanca", "Brescia Tabancası", "Ünlü Brescia ustalarının tabancası.", "it_modern", "a_pistol", 0],
	["in_tabanca2", "Gümüş Kakmalı Tabanca", "İsabetli tabanca.", "it_modern", "a_pistol2", 1100],
	# Cermen kabileleri
	["da_kilic", "Spatha (Cermen Kılıcı)", "Uzun demir kılıç.", "de_ancient", "a_sword", 0],
	["da_framea", "Framea (Mızrak)", "Cermenlerin ünlü mızrağı.", "de_ancient", "a_spear", 450],
	["da_balta", "Balta", "Savaş baltası.", "de_ancient", "a_axe", 700],
	["da_yay", "Yay", "Basit tahta yay.", "de_ancient", "a_bow", 0],
	["da_cirit", "Cirit", "Fırlatma mızrağı.", "de_ancient", "a_javelin", 0],
	# Kutsal Roma-Cermen
	["dm_kilic", "Uzun Kılıç", "Haç balçaklı kılıç.", "de_medieval", "a_sword", 0],
	["dm_topuz", "Topuz", "Demir topuz.", "de_medieval", "a_mace", 650],
	["dm_teber", "Hellebarde", "Alman teberi.", "de_medieval", "a_halberd", 1100],
	["dm_zweihander", "Zweihänder", "Dev iki elli kılıç.", "de_medieval", "a_greatsword", 1700],
	["dm_arbalet", "Armbrust (Arbalet)", "Ağır arbalet.", "de_medieval", "a_crossbow", 0],
	["dm_yay", "Yay", "Savaş yayı.", "de_medieval", "a_bow", 500],
	["dm_balta", "Fırlatma Baltası", "Kısa saplı balta.", "de_medieval", "a_throwaxe", 0],
	# Prusya
	["dn_kilic", "Pallasch", "Ağır süvari kılıcı.", "de_modern", "a_sword", 0],
	["dn_husar", "Hüsar Kılıcı", "Kavisli hafif süvari kılıcı.", "de_modern", "a_saber", 700, {"damage": 92.0}],
	["dn_tufek", "Potsdam Tüfeği", "Prusya piyadesinin çakmaklı tüfeği.", "de_modern", "a_flintlock", 0],
	["dn_jaeger", "Jäger Tüfeği", "Avcı birliklerinin yivli tüfeği.", "de_modern", "a_rifle", 1500],
	["dn_tabanca", "Tabanca", "Çakmaklı tabanca.", "de_modern", "a_pistol", 0],
	["dn_tabanca2", "Süvari Tabancası", "İsabetli tabanca.", "de_modern", "a_pistol2", 1100],
]

static var _all: Dictionary = {}


## Bütün silahlar (Osmanlı + diğer dönemler), ilk kullanımda bir kez oluşturulur.
static func all() -> Dictionary:
	if _all.is_empty():
		for id in WEAPONS.keys():
			_all[id] = WEAPONS[id]
		for e in EXTRA:
			var w: Dictionary = ARCHETYPES[e[4]].duplicate()
			w["name"] = e[1]
			w["desc"] = e[2]
			w["era"] = e[3]
			w["price"] = e[5]
			w["max_level"] = 5
			if not w.has("magazine"):
				w["magazine"] = 0
			if not w.has("reload_time"):
				w["reload_time"] = 1.0
			if not w.has("spread_deg"):
				w["spread_deg"] = 0.0
			if not w.has("recoil"):
				w["recoil"] = 0.0
			if not w.has("sound"):
				w["sound"] = "sword_swing"
			if e.size() > 6:
				for k in e[6].keys():
					w[k] = e[6][k]
			_all[e[0]] = w
	return _all


static func has(id: String) -> bool:
	return all().has(id)


static func get_weapon(id: String) -> Dictionary:
	return all().get(id, {})


static func ids_for_era(era_id: String, category: String = "") -> Array:
	var a := all()
	var out: Array = []
	for id in a.keys():
		if a[id].era == era_id and (category == "" or a[id].category == category):
			out.append(id)
	out.sort_custom(func(x, y): return int(a[x].price) < int(a[y].price))
	return out


static func upgrade_cost(id: String, current_level: int) -> int:
	var w := get_weapon(id)
	return int(w.get("base_upgrade_cost", 150)) * current_level


## Seviyeye göre güncellenmiş değerler.
static func stats_for_level(id: String, level: int) -> Dictionary:
	var w := get_weapon(id).duplicate()
	var l: int = max(1, level) - 1
	w.damage = float(w.damage) * (1.0 + 0.18 * l)
	w.reload_time = float(w.reload_time) * pow(0.92, l)
	if not w.get("melee", false):
		w.magazine = int(w.magazine) + (int(l / 2) if int(w.magazine) > 1 else 0)
	else:
		w.fire_interval = float(w.fire_interval) * pow(0.95, l)
	w.level = level
	return w

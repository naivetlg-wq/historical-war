class_name GameData
## Sefer verileri: birlik türleri, tarihle açılan buluşlar, teçhizat, başkentler.

## Birlik türü -> [savaştaki tür, kıyafet, güç çarpanı, ad, fiyat, açılış yılı]
const UNITS := {
	"yaya":     ["inf",    "turk_medieval", 1.0,  "Yaya",          8,  1299],
	"mizrakli": ["spear",  "turk_medieval", 1.0,  "Mızraklı",      9,  1299],
	"okcu":     ["archer", "turk_medieval", 1.0,  "Okçu",          10, 1299],
	"atli":     ["cav",    "turk_medieval", 1.0,  "Akıncı (atlı)", 18, 1299],
	"azap":     ["archer", "turk_medieval", 1.15, "Azap okçusu",   12, 1340],
	"yeniceri": ["inf",    "yeniceri",      1.4,  "Yeniçeri",      25, 1363],
	"sipahi":   ["cav",    "sipahi",        1.35, "Sipahi",        30, 1370],
	"tufekci":  ["musket", "yeniceri",      1.0,  "Tüfekli yeniçeri", 32, 1430],
}
const ORDER := ["atli", "sipahi", "yaya", "yeniceri", "mizrakli", "okcu", "azap", "tufekci"]

## Tarihle gelen buluşlar ve kurumlar (yıllar yaklaşık; oyun için sadeleştirilmiş)
const TECH := [
	{"year": 1299, "id": "baslangic", "title": "Kayı obası", "text": "Akıncı atlılar, yayalar, mızraklılar ve okçular ordunu oluşturur."},
	{"year": 1326, "id": "akce", "title": "İlk akçe", "text": "Kendi paranı bastın sayılır: şehirlerden gelen gelir artar."},
	{"year": 1330, "id": "zincir", "title": "Zincir zırh ustaları", "text": "Pazarlarda zincir zırh satılmaya başladı."},
	{"year": 1340, "id": "azap", "title": "Azaplar", "text": "Hafif zırhlı, okçu yaya birlikler: AZAP yazabilirsin."},
	{"year": 1363, "id": "yeniceri", "title": "Yeniçeri Ocağı", "text": "Devlete bağlı daimî piyade: kendi şehirlerinde YENİÇERİ yazabilirsin."},
	{"year": 1370, "id": "sipahi", "title": "Tımarlı sipahiler", "text": "Toprak karşılığı savaşan ağır atlılar: SİPAHİ yazabilirsin."},
	{"year": 1385, "id": "barut", "title": "Barut ve ilk toplar", "text": "Balkanlar'da toplar görülmeye başladı. Hisar kuşatmaları kolaylaşır."},
	{"year": 1430, "id": "tufek", "title": "Fitilli tüfek", "text": "Ateşli silahlar yaygınlaştı: TÜFEKLİ YENİÇERİ yazabilirsin."},
	{"year": 1453, "id": "buyuk_top", "title": "Büyük toplar", "text": "Dev toplar dökülüyor; en güçlü surlar bile yıkılabilir."},
]

## Kahraman teçhizatı: [ad, fiyat, açılış yılı, etki]
const GEAR := {
	"silah": [["Kılıç", 0, 1299, {"dmg": 1.0}], ["Pala", 60, 1299, {"dmg": 1.15}], ["Şamşir", 140, 1330, {"dmg": 1.3}], ["Gaddare", 260, 1400, {"dmg": 1.45}]],
	"zirh": [["Keçe kaftan", 0, 1299, {"hp": 0}], ["Pul zırh", 80, 1299, {"hp": 60}], ["Zincir zırh", 170, 1330, {"hp": 110}], ["Çukal zırh", 320, 1400, {"hp": 170}]],
	"kalkan": [["Kalkansız", 0, 1299, {"block": 0.0}], ["Ağaç kalkan", 30, 1299, {"block": 0.1}], ["Kalkan (demir umbolu)", 90, 1299, {"block": 0.2}]],
	"at": [["Türkmen atı", 0, 1299, {"speed": 1.0}], ["Kır at", 90, 1299, {"speed": 1.08}], ["Arap atı", 220, 1299, {"speed": 1.18}]],
}

## Her devletin başkenti: hükümdarla burada görüşülür
const CAPITALS := {
	"germiyan": "Kütahya", "karesi": "Balıkesir", "mentese": "Milas", "hamid": "Eğirdir", "esref": "Beyşehir",
	"karaman": "Larende", "candar": "Kastamonu", "inanc": "Ladik", "sahibata": "Karahisar", "selcuk": "Konya",
	"bizans": "Konstantinopolis", "trabzon": "Trabzon", "epir": "Arta", "ilhanli": "Tebriz", "memluk": "Kahire",
	"kilikya": "Sis", "gurcu": "Tiflis", "bulgar": "Tırnova", "sirp": "Üsküp", "macar": "Budin",
	"venedik": "Venedik", "ceneviz": "Galata", "kibris": "Lefkoşa", "hospitalier": "Limasol", "altinorda": "Saray",
}

## Savaş sesleri: dil -> ön ek (0 saldır, 1 safı tut, 2 okçular, 3 geri çekil, 4 yaralandım)
const BATTLE_VOICE := {"tr": "sav_tr", "fa": "sav_fa", "ar": "sav_ar", "hy": "sav_hy", "ka": "sav_ka",
	"bg": "sav_bg", "sr": "sav_sr", "hu": "sav_hu", "it": "sav_it", "fr": "sav_fr"}


static func unlocked(type: String, year: int) -> bool:
	return year >= int(UNITS[type][5])


static func army_total(army: Dictionary) -> int:
	var t := 0
	for k in army:
		t += int(army[k])
	return t


static func army_text(army: Dictionary) -> String:
	var parts: Array = []
	for k in ORDER:
		if int(army.get(k, 0)) > 0:
			parts.append("%s %d" % [UNITS[k][3].split(" ")[0], int(army[k])])
	return " · ".join(parts)


## Düşman ordusunun bileşimi (dile/devlete göre tarihî ağırlık)
static func enemy_mix(lang: String, n: int) -> Dictionary:
	var cav := 0.15
	var ar := 0.25
	var sp := 0.35
	match lang:
		"tr", "fa":          # Türkmen ve Moğol: atlı ve okçu ağırlıklı
			cav = 0.35; ar = 0.35; sp = 0.1
		"ar":                # Memlük: ağır atlı okçu
			cav = 0.4; ar = 0.25; sp = 0.15
		"fr", "it", "hu":    # Latin ve Macar: şövalye hücumu, arbaletçi
			cav = 0.25; ar = 0.25; sp = 0.25
		"el", "bg", "sr", "hy", "ka":
			cav = 0.15; ar = 0.25; sp = 0.4
	var c := int(round(n * cav))
	var a := int(round(n * ar))
	var s := int(round(n * sp))
	return {"e_cav": c, "e_archer": a, "e_spear": s, "e_inf": maxi(0, n - c - a - s)}

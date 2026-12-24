class_name GameData
## Sefer verileri: birlik türleri, tarihle açılan buluşlar, teçhizat, başkentler.

## Birlik türü -> [savaştaki tür, kıyafet, güç çarpanı, ad, fiyat, açılış yılı]
## Birlik türü -> [savaştaki tür, kıyafet, güç çarpanı, ad, fiyat, açılış yılı, silah]
## Savaştaki türler: inf (kılıç/balta/gürz), spear (mızrak), archer (yay), musket (tüfek),
## cav (atlı kılıç/mızrak), hbow (atlı okçu)
const UNITS := {
	"yaya":     ["inf",    "turk_medieval", 1.0,  "Kılıçlı yaya",  8,  1299, "sword"],
	"baltaci":  ["inf",    "turk_ancient", 1.1,  "Baltacı",       10, 1299, "axe"],
	"mizrakli": ["spear",  "turk_medieval+green", 1.0,  "Mızraklı",      9,  1299, "spear"],
	"okcu":     ["archer", "turk_ancient+ochre", 1.0,  "Okçu",          10, 1299, "bow"],
	"atli":     ["cav",    "turk_medieval+red", 1.0,  "Akıncı (atlı)", 18, 1299, "saber"],
	"atli_okcu":["hbow",   "ghaznavid", 1.0,  "Atlı okçu",     22, 1299, "bow"],
	"gurzlu":   ["inf",    "sipahi+brown",        1.3,  "Zırhlı gürzcü", 18, 1330, "mace"],
	"azap":     ["archer", "turk_medieval+saffron", 1.15, "Azap okçusu",   12, 1340, "bow"],
	"yeniceri": ["inf",    "yeniceri",      1.4,  "Yeniçeri",      25, 1363, "sword"],
	"sipahi":   ["cav",    "sipahi",        1.35, "Sipahi",        30, 1370, "spear"],
	"topcu":    ["cannon", "yeniceri+red",      1.0,  "Topçu (darbzen)", 60, 1385, ""],
	"teberdar": ["spear",  "yeniceri+green",      1.3,  "Teberdar",      22, 1400, "halberd"],
	"tufekci":  ["musket", "yeniceri+teal",      1.0,  "Tüfekli yeniçeri", 32, 1430, "musket"],
	"balyemez": ["cannon", "yeniceri+red",      1.6,  "Balyemez topu", 120, 1453, ""],
	"deli":     ["cav",    "turk_ancient+saffron",        1.25, "Deli süvari",   26, 1480, "spear"],
	"levent":   ["musket", "turk_medieval+blue", 1.1,  "Levent tüfekçisi", 34, 1520, "musket"],
	"sekban":   ["musket", "turk_ancient+green", 1.2,  "Sekban",        36, 1600, "musket"],
	"humbaraci":["cannon", "yeniceri+brown",      1.35, "Humbaracı (havan)", 90, 1730, ""],
	"cakmakli": ["musket", "yeniceri+ochre",      1.35, "Çakmaklı tüfekli", 40, 1700, "musket"],
	"nizam":    ["musket", "fr_line+red",      1.5,  "Nizam-ı Cedid neferi", 45, 1793, "musket"],
	"mansure":  ["musket", "fr_line",      1.6,  "Asakir-i Mansure", 50, 1826, "musket"],
	"suvari":   ["cav",    "fr_line+teal",        1.5,  "Nizamiye süvarisi", 48, 1834, "saber"],
	"mancinik": ["cannon", "turk_medieval", 1.0,  "Mancınık", 0, 1299, ""],
	"sahra_topu":["cannon","fr_line+brown",      2.0,  "Sahra topu",    150, 1840, ""],
}
const ORDER := ["atli", "atli_okcu", "deli", "sipahi", "suvari", "yaya", "baltaci", "gurzlu", "yeniceri", "mizrakli", "teberdar",
	"okcu", "azap", "tufekci", "levent", "sekban", "cakmakli", "nizam", "mansure", "topcu", "balyemez", "humbaraci", "sahra_topu"]

## DENEME SÜRÜMÜ: bütün birlikler ve teçhizat baştan açık (oyuncu hepsini deneyebilsin)
const TRIAL_ALL_OPEN := true

## Düşman birlik türleri -> [savaştaki tür, güç, silah, ad (bizim orduya katılınca hangi türe döner)]
const ENEMY_UNITS := {
	"e_inf":    ["inf",    1.0,  "",         "yaya"],
	"e_axe":    ["inf",    1.15, "axe",      "baltaci"],
	"e_spear":  ["spear",  1.0,  "spear",    "mizrakli"],
	"e_archer": ["archer", 1.0,  "bow",      "okcu"],
	"e_xbow":   ["archer", 1.15, "crossbow", "okcu"],
	"e_cav":    ["cav",    1.0,  "",         "atli"],
	"e_knight": ["cav",    1.55, "spear",    "atli"],
	"e_hbow":   ["hbow",   1.0,  "bow",      "atli_okcu"],
	"e_musket": ["musket", 1.2,  "musket",   "tufekci"],
	"e_cannon": ["cannon", 1.3,  "",         "topcu"],
}

## Tarihle gelen buluşlar ve kurumlar (yıllar yaklaşık; oyun için sadeleştirilmiş)
const TECH := [
	{"year": 1299, "id": "baslangic", "title": "Kayı obası", "text": "Akıncı atlılar, atlı okçular, yayalar, baltacılar, mızraklılar ve okçular ordunu oluşturur."},
	{"year": 1326, "id": "akce", "title": "İlk akçe", "text": "Kendi paranı bastın sayılır: şehirlerden gelen gelir artar."},
	{"year": 1330, "id": "zincir", "title": "Zincir zırh ustaları", "text": "Pazarlarda zincir zırh ve şamşir satılmaya başladı. Zırhlı gürzcüler yazılabilir."},
	{"year": 1340, "id": "azap", "title": "Azaplar", "text": "Hafif zırhlı, okçu yaya birlikler: AZAP yazabilirsin."},
	{"year": 1363, "id": "yeniceri", "title": "Yeniçeri Ocağı", "text": "Devlete bağlı daimî piyade: YENİÇERİ yazabilirsin."},
	{"year": 1370, "id": "sipahi", "title": "Tımarlı sipahiler", "text": "Toprak karşılığı savaşan ağır atlılar: SİPAHİ yazabilirsin."},
	{"year": 1385, "id": "barut", "title": "Barut ve ilk toplar", "text": "Darbzen topları ordulara girdi: TOPÇU yazabilirsin. Savaşta topların kanatlara dizilir."},
	{"year": 1400, "id": "teber", "title": "Teberdarlar", "text": "Uzun saplı teberli muhafızlar: TEBERDAR yazabilirsin."},
	{"year": 1430, "id": "tufek", "title": "Fitilli tüfek", "text": "Ateşli silahlar yaygınlaştı: TÜFEKLİ YENİÇERİ yazabilirsin."},
	{"year": 1453, "id": "buyuk_top", "title": "Balyemez toplar", "text": "Dev toplar dökülüyor; en güçlü surlar bile yıkılabilir. BALYEMEZ yazabilirsin."},
	{"year": 1480, "id": "deli", "title": "Deliler", "text": "Sınır boylarının gözü kara süvarileri: DELİ yazabilirsin."},
	{"year": 1500, "id": "yatagan", "title": "Yatağan", "text": "Kısa, kavisli yatağan pazarlarda."},
	{"year": 1520, "id": "levent", "title": "Levent tüfekçileri", "text": "Denizci tüfekçiler: LEVENT yazabilirsin."},
	{"year": 1600, "id": "sekban", "title": "Sekbanlar", "text": "Paralı tüfekli birlikler: SEKBAN yazabilirsin."},
	{"year": 1700, "id": "cakmak", "title": "Çakmaklı tüfek", "text": "Fitil yerine çakmak taşı: daha hızlı dolan tüfekler. ÇAKMAKLI TÜFEKLİ yazabilirsin."},
	{"year": 1730, "id": "humbara", "title": "Humbaracı Ocağı", "text": "Havan topları ve humbaralar: HUMBARACI yazabilirsin."},
	{"year": 1793, "id": "nizam", "title": "Nizam-ı Cedid", "text": "Avrupa usulü talimli piyade: NİZAM-I CEDİD NEFERİ yazabilirsin."},
	{"year": 1826, "id": "mansure", "title": "Asakir-i Mansure", "text": "Yeni düzen ordu: ASAKİR-İ MANSURE yazabilirsin."},
	{"year": 1834, "id": "suvari", "title": "Nizamiye süvarisi", "text": "Talimli düzenli süvari: SÜVARİ yazabilirsin."},
	{"year": 1840, "id": "sahra", "title": "Sahra topları", "text": "Hafif, çabuk kurulan toplar: SAHRA TOPU yazabilirsin."},
	{"year": 1850, "id": "son", "title": "1850", "text": "Hikâyenin sonuna geldin. Kurduğun devlet tarihe geçti."},
]

## Kahraman teçhizatı: [ad, fiyat, açılış yılı, etki]
const GEAR := {
	"silah": [["Kılıç", 0, 1299, {"dmg": 1.0}], ["Pala", 60, 1299, {"dmg": 1.15}], ["Şamşir", 140, 1330, {"dmg": 1.3}], ["Gaddare", 260, 1400, {"dmg": 1.45}],
		["Yatağan", 340, 1500, {"dmg": 1.55}], ["Kara kılıç", 420, 1600, {"dmg": 1.65}], ["Mahmudî kılıç", 520, 1800, {"dmg": 1.8}]],
	"zirh": [["Keçe kaftan", 0, 1299, {"hp": 0}], ["Pul zırh", 80, 1299, {"hp": 60}], ["Zincir zırh", 170, 1330, {"hp": 110}], ["Çukal zırh", 320, 1400, {"hp": 170}],
		["Krug zırh (levha)", 450, 1500, {"hp": 220}], ["Çelik göğüslük", 560, 1600, {"hp": 250}], ["Nizam üniforması + göğüslük", 600, 1800, {"hp": 270}]],
	"kalkan": [["Kalkansız", 0, 1299, {"block": 0.0}], ["Ağaç kalkan", 30, 1299, {"block": 0.1}], ["Kalkan (demir umbolu)", 90, 1299, {"block": 0.2}],
		["Kubbeli kalkan", 180, 1450, {"block": 0.28}], ["Gümüş kakmalı kalkan", 300, 1550, {"block": 0.34}]],
	"at": [["Türkmen atı", 0, 1299, {"speed": 1.0}], ["Kır at", 90, 1299, {"speed": 1.08}], ["Arap atı", 220, 1299, {"speed": 1.18}],
		["Macar süvari atı", 300, 1600, {"speed": 1.22}], ["Arap safkanı", 420, 1750, {"speed": 1.28}]],
}

## Her devletin başkenti: hükümdarla burada görüşülür
const CAPITALS := {
	"germiyan": "Kütahya", "karesi": "Balıkesir", "mentese": "Milas", "hamid": "Eğirdir", "esref": "Beyşehir",
	"karaman": "Larende", "candar": "Kastamonu", "inanc": "Ladik", "sahibata": "Karahisar", "selcuk": "Konya",
	"bizans": "Konstantinopolis", "trabzon": "Trabzon", "epir": "Arta", "ilhanli": "Tebriz", "memluk": "Kahire",
	"kilikya": "Sis", "gurcu": "Tiflis", "bulgar": "Tırnova", "sirp": "Üsküp", "macar": "Budin",
	"venedik": "Venedik", "ceneviz": "Cenova", "kibris": "Lefkoşa", "hospitalier": "Limasol", "altinorda": "Saray",
	"ingiltere": "Londra", "iskocya": "Edinburgh", "fransa": "Paris", "kutsalroma": "Aachen", "bohemya": "Prag", "danimarka": "Kopenhag",
	"isvec": "Stockholm", "norvec": "Bergen", "toton": "Marienburg", "polonya": "Krakov", "litvanya": "Vilnius", "novgorod": "Novgorod",
	"vladimir": "Vladimir", "galicya": "Lviv", "kastilya": "Toledo", "aragon": "Barselona", "portekiz": "Lizbon", "girnata": "Gırnata",
	"papalik": "Roma", "floransa": "Floransa", "napoli": "Napoli", "sicilya": "Palermo", "atina": "Atina", "ahaya": "Andravida",
	"bosna": "Bobovac", "merini": "Fas", "zeyyani": "Tilimsan", "hafsi": "Tunus", "mekke": "Mekke", "resuli": "Taiz", "zeydi": "San'a",
	"bedevi": "Necd obası", "sirvan": "Şamahı", "hurmuz": "Hürmüz",
}

## Savaş sesleri: dil -> ön ek (0 saldır, 1 safı tut, 2 okçular, 3 geri çekil, 4 yaralandım)
const BATTLE_VOICE := {"tr": "sav_tr", "fa": "sav_fa", "ar": "sav_ar", "hy": "sav_hy", "ka": "sav_ka",
	"bg": "sav_bg", "sr": "sav_sr", "hu": "sav_hu", "it": "sav_it", "fr": "sav_fr"}


static func unlocked(type: String, year: int) -> bool:
	return TRIAL_ALL_OPEN or year >= int(UNITS[type][5])


static func gear_open(item: Array, year: int) -> bool:
	return TRIAL_ALL_OPEN or year >= int(item[2])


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
static func enemy_mix(lang: String, n: int, year := 1299) -> Dictionary:
	# her dilin/devletin tarihî ordusu: tür -> oran (kalan kılıçlı yaya)
	var w: Dictionary = {"e_cav": 0.15, "e_archer": 0.25, "e_spear": 0.35}
	match lang:
		"tr":                # Türkmen beylikleri: atlı okçu ağırlıklı
			w = {"e_hbow": 0.25, "e_cav": 0.15, "e_archer": 0.25, "e_spear": 0.1}
		"fa":                # İlhanlı (Moğol): atlı okçu ordusu
			w = {"e_hbow": 0.4, "e_cav": 0.15, "e_archer": 0.15, "e_spear": 0.1}
		"ar":                # Memlük: ağır atlı, atlı okçu
			w = {"e_hbow": 0.2, "e_knight": 0.15, "e_cav": 0.1, "e_archer": 0.2, "e_spear": 0.15}
		"fr", "hu":          # Latin şövalyeleri, Macar atlıları
			w = {"e_knight": 0.2, "e_cav": 0.1, "e_xbow": 0.2, "e_spear": 0.25}
		"it":                # Venedik ve Ceneviz: arbaletçi denizciler
			w = {"e_knight": 0.08, "e_xbow": 0.35, "e_spear": 0.3}
		"el":                # Bizans: mızraklı, okçu, ağır atlı, Varang baltacıları
			w = {"e_cav": 0.12, "e_knight": 0.06, "e_archer": 0.22, "e_spear": 0.35, "e_axe": 0.1}
		"bg", "sr":
			w = {"e_cav": 0.12, "e_knight": 0.06, "e_archer": 0.2, "e_spear": 0.35, "e_axe": 0.08}
		"hy", "ka":
			w = {"e_cav": 0.18, "e_archer": 0.25, "e_spear": 0.35, "e_axe": 0.06}
	# zamanla düşman da tüfek ve top kullanır
	if year >= 1430:
		var m := clampf((year - 1430) / 200.0, 0.1, 0.45)
		w["e_musket"] = m
		for k in ["e_archer", "e_xbow", "e_hbow"]:
			if w.has(k):
				w[k] = float(w[k]) * (1.0 - m * 1.6)
	if year >= 1400 and n >= 40:
		w["e_cannon"] = 0.03
	if year >= 1700:
		# cephe savaşı çağı: tüfekli piyade ve toplar
		w = {"e_musket": 0.62, "e_cav": 0.14, "e_spear": 0.06, "e_cannon": 0.05}
	var out := {}
	var used := 0
	for k in w:
		var c := int(round(n * float(w[k])))
		out[k] = c
		used += c
	out["e_inf"] = maxi(0, n - used)
	return out


# ================================================================= KİŞİLER VE KONUŞMALAR
## Devletin büyüklüğü: hükümdar ordusu ve komutan onurları
const REALM := {
	"osmanli": [90, [80, 65]],
	"bizans": [150, [90, 75, 60]], "ilhanli": [150, [90, 75, 60]], "memluk": [150, [90, 75, 60]],
	"altinorda": [150, [90, 75, 60]], "macar": [150, [90, 75, 60]], "sirp": [150, [85, 70, 55]],
	"bulgar": [100, [80, 60]], "karaman": [100, [80, 60]], "germiyan": [100, [80, 60]],
	"venedik": [100, [80, 60]], "trabzon": [90, [75, 55]],
	"ingiltere": [150, [90, 75, 60]], "fransa": [150, [90, 75, 60]], "kutsalroma": [150, [90, 75, 60]], "kastilya": [130, [85, 65]],
	"aragon": [110, [80, 60]], "merini": [130, [85, 65]], "hafsi": [110, [80, 60]], "polonya": [100, [80, 60]], "vladimir": [100, [80, 60]],
	"napoli": [100, [80, 60]], "toton": [100, [85, 60]], "litvanya": [90, [75, 55]], "novgorod": [90, [75, 55]], "iskocya": [80, [70]],
	"danimarka": [80, [70]], "bohemya": [90, [75]], "zeyyani": [80, [70]], "resuli": [90, [75]], "papalik": [70, [65]],
}
const REALM_SMALL := [60, [65]]

## Komutan adları (dile göre)
const LORD_NAMES := {
	"tr": ["Umur Bey", "Saruhan Bey", "Hızır Bey", "Kara Timurtaş", "Aybek Bey", "Sungur Bey", "Turgut Alp", "Gündüz Alp", "Hasan Bey", "Aydın Bey", "Ilyas Bey", "Yahşi Bey", "Kutlu Bey", "Ertan Bey", "Kaya Alp", "Doğan Bey"],
	"el": ["Mihail Kantakuzenos", "Aleksios Filanthropenos", "Yorgios Muzalon", "Andronikos Paleologos", "Teodoros Metohites", "Yohannes Vatatzes", "Nikeforos Hunos", "Manuel Tarhaniotes", "Aleksios Apokaukos", "Teodoros Sinadenos"],
	"fa": ["Emir Çoban", "Kutluşah Noyan", "Sutay Noyan", "Emir İrencin", "Ali Padişah", "Emir Hüseyin", "Emir Mahmud", "Noyan Tuğan"],
	"ar": ["Emir Salar", "Emir Karasungur", "Emir Tengiz", "Emir Aytemiş", "Emir Kavsun", "Emir Akkuş", "Emir Bektemur"],
	"hy": ["Baron Oşin", "Baron Vasil", "Baron Konstantin", "Baron Levon", "Baron Smbat", "Baron Grigor"],
	"ka": ["Eristavi Beka", "Eristavi Kvarkvare", "Mtavari Zakaria", "Eristavi Vahtang", "Eristavi Rati"],
	"bg": ["Boyar Aldimir", "Voyvoda Momçil", "Boyar Şişman", "Boyar Radoslav", "Boyar Dragan"],
	"sr": ["Voyvoda Vukaşin", "Knez Lazar", "Voyvoda Uglješa", "Çelnik Radiç", "Voyvoda Nikola", "Voyvoda Branko"],
	"hu": ["Nádor Amadé Aba", "Ispán Máté Csák", "Ispán László Kán", "Vajda Tamás", "Ispán Miklós"],
	"it": ["Kaptan Marco Dandolo", "Kaptan Benedetto Zaccaria", "Kaptan Pietro Gradenigo", "Konsolos Lanfranco Doria", "Kaptan Andrea Morosini"],
	"fr": ["Şövalye Jean de Lusignan", "Şövalye Guy d'Ibelin", "Şövalye Foulques de Villaret", "Şövalye Raymond de Béziers", "Şövalye Hugues de Brienne"],
}
const LORD_NAMES_EXTRA := {
	"en": ["Sir John de Warenne", "Sir Aymer de Valence", "Sir Henry Percy", "Sir Robert Clifford", "Sir Hugh Despenser", "Sir Roger Mortimer"],
	"de": ["Graf Rudolf", "Herzog Heinrich", "Graf Albrecht", "Ritter Konrad von Thüringen", "Markgraf Otto", "Graf Eberhard"],
	"es": ["Don Juan Manuel", "Don Alfonso de la Cerda", "Don Roger de Flor", "Don Berenguer de Entença", "Don Pedro Ponce", "Don Rodrigo Álvarez"],
	"ru": ["Knyaz Mihail", "Voyvoda Dmitri", "Knyaz Yuri", "Boyar Fyodor", "Knyaz Daniil", "Voyvoda Akinf"],
	"pl": ["Pan Bolesław", "Kasztelan Przemysł", "Wojewoda Mikołaj", "Pan Jan z Tęczyna", "Kasztelan Spycimir", "Pan Wincenty"],
}
const FIRST_NAMES := {
	"en": ["John", "William", "Thomas", "Robert", "Richard", "Henry"],
	"de": ["Konrad", "Heinrich", "Otto", "Friedrich", "Albrecht", "Ulrich"],
	"es": ["Juan", "Pedro", "Rodrigo", "Diego", "Alfonso", "Jaume"],
	"ru": ["Ivan", "Dmitri", "Mihail", "Yuri", "Fyodor", "Andrey"],
	"pl": ["Jan", "Bolesław", "Kazimierz", "Mikołaj", "Wojciech", "Stanisław"],
	"tr": ["Ahmed", "Mehmed", "Hasan", "Yusuf", "Ali", "İbrahim", "Mustafa", "Halil", "Davud", "Kasım", "Turgut", "Aydın"],
	"el": ["Yorgios", "Nikolaos", "Konstantinos", "Mihail", "Yohannes", "Teodoros", "Dimitrios", "Manuel"],
	"fa": ["Hasan", "Mahmud", "Rüstem", "Behram", "Ferruh", "Celal"],
	"ar": ["Ahmed", "Muhammed", "Yusuf", "Halil", "Salih", "Ömer"],
	"hy": ["Levon", "Hetum", "Vasil", "Grigor", "Smbat", "Toros"],
	"ka": ["Giorgi", "Davit", "Bagrat", "Vahtang", "Zakaria"],
	"bg": ["İvan", "Petır", "Todor", "Stefan", "Radoslav"],
	"sr": ["Stefan", "Lazar", "Vuk", "Miloş", "Nikola", "Uroş"],
	"hu": ["András", "István", "László", "Miklós", "János"],
	"it": ["Marco", "Giovanni", "Pietro", "Andrea", "Nicolò"],
	"fr": ["Jean", "Guy", "Hugues", "Pierre", "Guillaume"],
}
## Şehir yöneticisinin unvanı (dile göre)
const GOVERNOR := {"tr": "Subaşı", "el": "Kefalis", "fa": "Daruga", "ar": "Vali", "hy": "Baron", "ka": "Eristavi",
	"bg": "Boyar", "sr": "Knez", "hu": "Ispán", "it": "Podestà", "fr": "Bailli", "en": "Sheriff", "de": "Vogt", "es": "Alcaide", "ru": "Posadnik", "pl": "Kasztelan"}

## İlişkiye göre ilk söz (kendi dilinde) ve Türkçesi. g: dost, n: tarafsız, h: düşman
const GREET := {
	"tr": {"g": ["Hoş geldin dostum! Sana nasıl yardımcı olabilirim?", ""], "n": ["Merhaba yolcu. Buyur, dinliyorum.", ""], "h": ["Ne işin var burada? Çabuk söyle, sonra defol git!", ""]},
	"el": {"g": ["Καλώς ήρθες, φίλε μου! Πώς μπορώ να σε βοηθήσω;", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Χαίρε, οδοιπόρε. Λέγε, σε ακούω.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["Τι θέλεις εδώ; Πες γρήγορα και φύγε!", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"fa": {"g": ["خوش آمدی دوست من! چگونه می‌توانم کمکت کنم؟", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["سلام، ای مسافر. بگو، گوش می‌دهم.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["اینجا چه می‌خواهی؟ زود بگو و برو!", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"ar": {"g": ["أهلاً وسهلاً يا صديقي! كيف أستطيع أن أساعدك؟", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["السلام عليك أيها المسافر. تفضّل، أنا أسمعك.", "Selam sana yolcu. Buyur, dinliyorum."],
		"h": ["ماذا تريد هنا؟ قل بسرعة ثم ارحل!", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"hy": {"g": ["Բարի գալուստ, բարեկամս։ Ինչո՞վ կարող եմ օգնել քեզ։", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Բարև, ճամփորդ։ Ասա, լսում եմ։", "Merhaba yolcu. Söyle, dinliyorum."],
		"h": ["Ի՞նչ ես ուզում այստեղ։ Շուտ ասա ու հեռացիր։", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"ka": {"g": ["კეთილი იყოს შენი მობრძანება, მეგობარო! რით შემიძლია დაგეხმარო?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["გამარჯობა, მგზავრო. თქვი, გისმენ.", "Merhaba yolcu. Söyle, dinliyorum."],
		"h": ["აქ რა გინდა? მალე თქვი და წადი!", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"bg": {"g": ["Добре дошъл, приятелю! С какво мога да ти помогна?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Здравей, пътнико. Казвай, слушам те.", "Merhaba yolcu. Söyle, dinliyorum."],
		"h": ["Какво търсиш тук? Казвай бързо и се махай!", "Burada ne arıyorsun? Çabuk söyle ve git!"]},
	"sr": {"g": ["Добро дошао, пријатељу! Како могу да ти помогнем?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Здраво, путниче. Говори, слушам те.", "Merhaba yolcu. Söyle, dinliyorum."],
		"h": ["Шта тражиш овде? Реци брзо и губи се!", "Burada ne arıyorsun? Çabuk söyle ve git!"]},
	"hu": {"g": ["Isten hozott, barátom! Miben segíthetek?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Üdv, vándor. Mondd, hallgatlak.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["Mit keresel itt? Mondd gyorsan, aztán takarodj!", "Burada ne arıyorsun? Çabuk söyle ve git!"]},
	"it": {"g": ["Benvenuto, amico mio! Come posso aiutarti?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Salve, viandante. Parla, ti ascolto.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["Che cosa vuoi qui? Parla in fretta e vattene!", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"fr": {"g": ["Bienvenue, mon ami ! Comment puis-je t'aider ?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Salut, voyageur. Parle, je t'écoute.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["Que veux-tu ici ? Parle vite, puis va-t'en !", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"en": {"g": ["Welcome, friend! How may I help you?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Greetings, traveller. Speak, I am listening.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["What do you want here? Say it quickly and be gone!", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"de": {"g": ["Willkommen, mein Freund! Wie kann ich dir helfen?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Sei gegrüßt, Wanderer. Sprich, ich höre.", "Selam gezgin. Söyle, dinliyorum."],
		"h": ["Was willst du hier? Sprich schnell und verschwinde!", "Burada ne istiyorsun? Çabuk söyle ve defol!"]},
	"es": {"g": ["¡Bienvenido, amigo! ¿En qué puedo ayudarte?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Salud, viajero. Habla, te escucho.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["¿Qué buscas aquí? ¡Dilo rápido y lárgate!", "Burada ne arıyorsun? Çabuk söyle ve defol!"]},
	"ru": {"g": ["Добро пожаловать, друг! Чем могу помочь?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Здравствуй, путник. Говори, я слушаю.", "Selam yolcu. Söyle, dinliyorum."],
		"h": ["Чего тебе здесь надо? Говори быстро и уходи!", "Burada ne istiyorsun? Çabuk söyle ve git!"]},
	"pl": {"g": ["Witaj, przyjacielu! Jak mogę ci pomóc?", "Hoş geldin dostum! Sana nasıl yardım edebilirim?"],
		"n": ["Witaj, wędrowcze. Mów, słucham.", "Selam gezgin. Söyle, dinliyorum."],
		"h": ["Czego tu szukasz? Mów szybko i odejdź!", "Burada ne arıyorsun? Çabuk söyle ve git!"]},
}

## Tarihî olaylar: taht kavgaları, bölünmeler, iç savaşlar (yıl, devlet, isyancıların adı, lider, haber)
const HISTORY := [
	{"year": 1301, "fid": "macar", "name": "Csák Máté'nin adamları", "leader": "Ispán Máté Csák", "text": "Árpád hanedanı sona erdi! Macar beyleri tahta göz dikti; Csák Máté ayaklandı."},
	{"year": 1309, "fid": "memluk", "name": "Baybars el-Caşnigir yanlıları", "leader": "Emir Baybars el-Caşnigir", "text": "Kahire'de emirler sultana karşı ayaklandı; Baybars el-Caşnigir tahtı istiyor."},
	{"year": 1321, "fid": "bizans", "name": "Genç Andronikos yanlıları", "leader": "III. Andronikos", "text": "Bizans'ta taht kavgası! Genç Andronikos dedesine karşı ayaklandı.", "invite": true},
	{"year": 1335, "fid": "ilhanli", "name": "Çobanoğulları", "leader": "Küçük Hasan", "text": "Ebu Said Han öldü; İlhanlı devleti parçalanıyor! Çobanoğulları kendi hanlarını ilan etti."},
	{"year": 1341, "fid": "bizans", "name": "Kantakuzenos yanlıları", "leader": "Yuannis Kantakuzenos", "text": "Bizans yine iç savaşta! Kantakuzenos kendini imparator ilan etti ve Türk beylerinden yardım istiyor.", "invite": true},
	{"year": 1355, "fid": "sirp", "name": "Mrnjavčević kardeşler", "leader": "Voyvoda Vukaşin", "text": "Çar Duşan öldü; Sırp İmparatorluğu bölünüyor! Vukaşin ve kardeşi güneyde kendi devletlerini kuruyor."},
	{"year": 1359, "fid": "altinorda", "name": "Mamay'ın Ordası", "leader": "Emir Mamay", "text": "Altın Orda'da Büyük Karışıklık başladı; Mamay kendi hanını tahta çıkarıyor."},
	{"year": 1371, "fid": "bulgar", "name": "Vidin Çarlığı", "leader": "İvan Sratsimir", "text": "Bulgaristan ikiye bölündü: Vidin ayrı çar seçti."},
	{"year": 1376, "fid": "bizans", "name": "IV. Andronikos yanlıları", "leader": "IV. Andronikos", "text": "Bizans'ta oğul babaya karşı: IV. Andronikos tahtı ele geçirmek için ayaklandı.", "invite": true},
	{"year": 1390, "fid": "bizans", "name": "VII. Yuannis yanlıları", "leader": "VII. Yuannis", "text": "Bizans'ta yeni taht kavgası: VII. Yuannis amcasına karşı ayaklandı."},
	{"year": 1395, "fid": "karaman", "name": "Karaman beyzadeleri", "leader": "Mahmud Bey", "text": "Karaman'da kardeşler arasında beylik kavgası çıktı."},
	{"year": 1410, "fid": "macar", "name": "Macar soyluları birliği", "leader": "Ispán Miklós", "text": "Macar soyluları krala karşı birleşti."},
	{"year": 1440, "fid": "sirp", "name": "Sırp despotluk kavgası", "leader": "Voyvoda Branko", "text": "Sırp despotluğunda veraset kavgası."},
	{"year": 1470, "fid": "memluk", "name": "Memlük emirleri", "leader": "Emir Akkuş", "text": "Memlük emirleri yeni sultan için birbirine girdi."},
]



## Düşman askerinin kıyafeti: devletin diline, birlik türüne ve çağa göre
const ENEMY_OUTFITS := {
	"el": {"inf": "byzantine", "spear": "byzantine+red", "archer": "byzantine+green", "e_axe": "landsknecht+red", "cav": "byzantine+blue", "e_knight": "byzantine+brown", "hbow": "byzantine+ochre", "musket": "fr_line+red"},
	"bg": {"inf": "byzantine+brown", "spear": "landsknecht+brown", "archer": "byzantine+green", "e_axe": "landsknecht", "cav": "byzantine+teal", "e_knight": "fr_knight+hre", "hbow": "turk_ancient+green", "musket": "fr_line+green"},
	"sr": {"inf": "byzantine+red", "spear": "landsknecht+red", "archer": "byzantine+ochre", "e_axe": "landsknecht+brown", "cav": "byzantine+saffron", "e_knight": "fr_knight+hre", "hbow": "turk_ancient+red", "musket": "fr_line+red"},
	"fa": {"inf": "sasanian", "spear": "sasanian+teal", "archer": "ghaznavid+ochre", "cav": "ghaznavid+purple", "e_knight": "sasanian+saffron", "hbow": "ghaznavid+brown", "musket": "safavid"},
	"ar": {"inf": "umayyad", "spear": "umayyad+green", "archer": "safavid+ochre", "cav": "safavid", "e_knight": "sasanian+red", "hbow": "safavid+red", "musket": "safavid+green"},
	"hy": {"inf": "byzantine+green", "spear": "landsknecht+teal", "archer": "byzantine+ochre", "e_axe": "landsknecht+green", "cav": "sasanian+green", "e_knight": "sasanian+purple", "hbow": "sasanian+brown", "musket": "fr_line+green"},
	"ka": {"inf": "byzantine+teal", "spear": "landsknecht+teal", "archer": "byzantine+ochre", "e_axe": "landsknecht+red", "cav": "sasanian+red", "e_knight": "byzantine+brown", "hbow": "sasanian+teal", "musket": "fr_line+teal"},
	"hu": {"inf": "landsknecht+blue", "spear": "landsknecht+red", "archer": "landsknecht", "e_xbow": "landsknecht", "cav": "turk_ancient+blue", "e_knight": "fr_knight+hre", "hbow": "turk_ancient+teal", "musket": "fr_line+white"},
	"it": {"inf": "tercio", "spear": "landsknecht", "archer": "landsknecht+red", "e_xbow": "landsknecht+red", "cav": "fr_knight+cru", "e_knight": "fr_knight+cru", "hbow": "landsknecht+red", "musket": "fr_line+green"},
	"fr": {"inf": "fr_knight+en", "spear": "landsknecht+blue", "archer": "landsknecht+blue", "e_xbow": "landsknecht+blue", "cav": "fr_knight", "e_knight": "fr_knight+cru", "hbow": "fr_knight", "musket": "fr_line"},
	"en": {"inf": "fr_knight+en", "spear": "landsknecht+red", "archer": "landsknecht+red", "e_xbow": "landsknecht+red", "cav": "fr_knight+en", "e_knight": "fr_knight+en", "hbow": "landsknecht+white", "musket": "fr_line+red"},
	"de": {"inf": "landsknecht", "spear": "landsknecht+brown", "archer": "landsknecht+ochre", "e_xbow": "landsknecht+ochre", "cav": "fr_knight+hre", "e_knight": "fr_knight+hre", "hbow": "landsknecht+white", "musket": "fr_line+blue"},
	"es": {"inf": "tercio+red", "spear": "tercio", "archer": "landsknecht+saffron", "e_xbow": "landsknecht+saffron", "cav": "fr_knight+cru", "e_knight": "fr_knight+cru", "hbow": "tercio+ochre", "musket": "fr_line+white"},
	"ru": {"inf": "byzantine+red", "spear": "byzantine+brown", "archer": "turk_ancient+red", "e_axe": "landsknecht+brown", "cav": "turk_ancient+brown", "e_knight": "byzantine+saffron", "hbow": "turk_ancient+green", "musket": "fr_line+green"},
	"pl": {"inf": "landsknecht+red", "spear": "landsknecht+white", "archer": "landsknecht+red", "e_xbow": "landsknecht+white", "cav": "sipahi+red", "e_knight": "fr_knight+hre", "hbow": "sipahi+white", "musket": "fr_line+white"},
	"tr": {"inf": "turk_ancient+green", "spear": "turk_medieval+brown", "archer": "turk_medieval+ochre", "e_axe": "turk_ancient+red", "cav": "sipahi+purple", "e_knight": "sipahi+green", "hbow": "turk_ancient+saffron", "musket": "yeniceri+green"},
}


static func enemy_outfit(lang: String, type: String, fallback: String, year := 1299) -> String:
	var t: Dictionary = ENEMY_OUTFITS.get(lang, {})
	if t.is_empty():
		return fallback
	# çağ değiştikçe kıyafet de değişir
	var e0: Array = ENEMY_UNITS.get(type, ENEMY_UNITS.e_inf)
	var k0: String = str(e0[0])
	var euro: bool = lang in ["it", "fr", "hu", "sr", "bg", "el", "hy", "ka", "en", "de", "es", "ru", "pl"]
	if year >= 1700 and k0 in ["inf", "spear", "archer", "musket"]:
		return str(t.get("musket", "fr_line"))
	if year >= 1500 and euro and k0 in ["inf", "spear"]:
		return {"it": "tercio", "fr": "tercio+blue", "hu": "landsknecht+blue", "sr": "landsknecht+red", "bg": "landsknecht+green", "el": "landsknecht+purple", "en": "tercio+red", "es": "tercio", "de": "landsknecht", "pl": "landsknecht+red", "ru": "byzantine+red"}.get(lang, "landsknecht")
	var e0k: String = str(ENEMY_UNITS.get(type, ENEMY_UNITS.e_inf)[0])
	if e0k in ["cav", "hbow"] or type == "e_knight":
		var ec := era_cav(lang, year)
		if ec != "":
			return ec
	if t.has(type):
		return t[type]
	var e: Array = ENEMY_UNITS.get(type, ENEMY_UNITS.e_inf)
	var k: String = str(e[0])
	if k == "cannon":
		k = "musket" if year >= 1450 else "inf"
	return str(t.get(k, t.get("inf", fallback)))



## Osmanlı tarihî akışı: oyuncu el sürmese de bu şehirler zamanı gelince Osmanlı'ya geçer (oyuncunun değilse)
const OTTOMAN_CONQUESTS := [
	[1299, "Bilecik"], [1299, "İnegöl"], [1299, "Yenişehir"], [1300, "Karacahisar"], [1326, "Bursa"],
	[1331, "İznik"], [1337, "İzmit"], [1345, "Balıkesir"], [1354, "Gelibolu"], [1361, "Edirne"], [1363, "Filibe"],
	[1375, "Kütahya"], [1385, "Sofya"], [1387, "Selanik"], [1390, "Konya"], [1392, "Üsküp"], [1393, "Tırnova"],
	[1396, "Vidin"], [1453, "Konstantinopolis"], [1461, "Trabzon"], [1517, "Kahire"], [1521, "Belgrad"], [1526, "Budin"],
]
## Osmanlı hükümdarları (yıl -> ad)
const OTTOMAN_RULERS := [[1299, "Osman Gazi"], [1324, "Orhan Gazi"], [1362, "I. Murad"], [1389, "Yıldırım Bayezid"],
	[1413, "Çelebi Mehmed"], [1421, "II. Murad"], [1451, "Fatih Sultan Mehmed"], [1481, "II. Bayezid"], [1512, "Yavuz Sultan Selim"],
	[1520, "Kanuni Sultan Süleyman"], [1566, "II. Selim"], [1603, "I. Ahmed"], [1623, "IV. Murad"], [1648, "IV. Mehmed"],
	[1703, "III. Ahmed"], [1789, "III. Selim"], [1808, "II. Mahmud"], [1839, "Abdülmecid"]]
## Çöküşler: o yıl gelince devlet dağılır, toprakları isyancılara/komşulara geçer
const COLLAPSES := [[1335, "ilhanli"], [1381, "karesi"], [1390, "germiyan"], [1390, "candar"], [1402, "aydin"], [1461, "trabzon"], [1453, "bizans"], [1517, "memluk"]]



# ================================================================= OYUNCUNUN MİLLETİ
## dil -> [ad, başlangıç şehri, varsayılan isim, unvan, hikâye, müzik kültürü]
const NATIONS := {
	"tr": ["Türk", "Söğüt", "Alptekin", "Bey", "Anadolu'da doğup büyümüş bir Türkmen aşiretinin alpisin. Kimsenin adamı değilsin; kendi yolunu çizeceksin.", "turk"],
	"el": ["Bizans", "İznik", "Yorgios", "", "Çöken bir imparatorluğun küçük bir toprak sahibisin. Ya Bizans'ı ayağa kaldıracak ya da kendi devletini kuracaksın.", "it"],
	"it": ["Venedik", "Galata", "Marco", "", "Doğu'ya ticaret için gelmiş bir İtalyan maceracısın. Kılıcın ve altının seni nereye götürürse.", "it"],
	"fr": ["Fransız", "Limasol", "Guy", "Sir", "Haçlı devletlerinden geriye kalan Latin şövalyelerindensin. Doğu'da kendine bir krallık arıyorsun.", "fr"],
	"ar": ["Arap", "Halep", "Yusuf", "Emir", "Suriye çöllerinde yetişmiş bir Arap savaşçısısın. Memlük sultanlarının gölgesinde adını duyuracaksın.", "arab"],
	"fa": ["İran", "Tebriz", "Rüstem", "", "İlhanlı ülkesinde doğmuş bir İranlı savaşçısın. Moğolların gücü sarsılırken fırsatını kollayacaksın.", "arab"],
	"hu": ["Macar", "Budin", "András", "", "Macar ovalarında yetişmiş bir atlısın. Krallık karışıklık içindeyken kendi kaderini çizeceksin.", "de"],
	"sr": ["Sırp", "Üsküp", "Stefan", "", "Balkan dağlarında doğmuş bir Sırp savaşçısısın. Krallar ve despotlar arasında kendi yerini edineceksin.", "de"],
	"bg": ["Bulgar", "Tırnova", "İvan", "", "Bulgar çarlığının bir boyar oğlusun. Komşular sınırlarını zorlarken kılıcını kuşanacaksın.", "de"],
	"hy": ["Ermeni", "Sis", "Levon", "Baron", "Kilikya dağlarında yetişmiş bir Ermeni savaşçısısın. Küçük krallığın büyük komşuları arasında hayatta kalacaksın.", "it"],
	"ka": ["Gürcü", "Tiflis", "Giorgi", "", "Kafkas dağlarından bir Gürcü savaşçısısın. Moğol ve Türk akınları arasında yurdunu koruyacaksın.", "de"],
	"en": ["İngiliz", "Londra", "Edward", "Sir", "Kral Edward'ın İngiltere'sinde topraksız bir şövalyesin. İskoç ve Fransız savaşlarının ortasında kendi sancağını dikeceksin.", "en"],
	"de": ["Alman", "Nürnberg", "Konrad", "Ritter", "Kutsal Roma İmparatorluğu'nun küçük bir şövalyesisin. Prensler birbirini yerken kılıcınla kendine toprak kazanacaksın.", "de"],
	"es": ["İspanyol", "Toledo", "Rodrigo", "Don", "Kastilya'nın sınır boylarında yetişmiş bir şövalyesin. Reconquista sürerken kendi adını duyuracaksın.", "it"],
	"ru": ["Rus", "Moskova", "Dmitri", "Knyaz", "Altın Orda'ya haraç veren Rus knezliklerinde doğdun. Moğol boyunduruğundan çıkıp kendi knezliğini kuracaksın.", "de"],
	"pl": ["Leh", "Krakov", "Bolesław", "Pan", "Parçalanmış Leh krallığının bir soylu atlısısın. Prensler taç için çekişirken kendi yerini alacaksın.", "de"],
}


## Oyuncunun milletine göre birliklerin kıyafeti
static func player_outfit(nation: String, type: String, year: int) -> String:
	var u: Array = UNITS.get(type, UNITS.yaya)
	if nation == "tr" or nation == "":
		# eski çağ birliği yeni çağda: kıyafeti çağına göre (1300 akıncısı 1700'de sipahi, 1800'de nizam)
		var k0: String = str(u[0])
		var uy: int = int(u[5])
		if k0 in ["cav", "hbow"] and uy < 1500:
			var ec0 := era_cav("tr", year)
			if ec0 != "":
				return ec0
		if k0 in ["inf", "spear", "archer", "musket"] and uy < 1700 and year >= 1790:
			return "fr_line+red"
		if k0 in ["inf", "spear", "archer"] and uy < 1450 and year >= 1550:
			return {"inf": "yeniceri+brown", "spear": "yeniceri+green", "archer": "yeniceri+ochre"}[k0]
		return str(u[1])
	var kind: String = str(u[0])
	var t: Dictionary = ENEMY_OUTFITS.get(nation, {})
	if kind == "cannon":
		kind = "musket" if year >= 1450 else "inf"
	if year >= 1700 and kind in ["inf", "spear", "archer"]:
		kind = "musket"
	if kind in ["cav", "hbow"]:
		var ec := era_cav(nation, year)
		if ec != "":
			return ec
	return str(t.get(kind, t.get("inf", u[1])))


## Atlıların çağa göre üniforması (1400'lük zırh 1700'de görünmesin)
static func era_cav(nation: String, year: int) -> String:
	var col: String = str({"tr": "red", "el": "purple", "it": "green", "fr": "blue", "ar": "green", "fa": "teal", "hu": "blue", "sr": "red",
		"bg": "green", "hy": "red", "ka": "teal", "en": "red", "de": "white", "es": "ochre", "ru": "green", "pl": "red"}.get(nation, "brown"))
	var east: bool = nation in ["tr", "ar", "fa"]
	if year >= 1790:
		return "fr_line+" + col                         # nizam süvarisi / dragon / hussar üniforması
	if year >= 1650:
		return ("sipahi+" + col) if east else ("fr_line+" + col)
	if year >= 1500:
		return ("sipahi+" + col) if east else ("tercio+" + col)   # zırhlı süvari (kürasiyer)
	return ""


## Oyuncunun ordusunun savaş sözü: Türkçe satır -> o milletin dilindeki karşılığı
static func player_voice(nation: String, line: String) -> String:
	if nation == "tr" or nation == "":
		return line
	var lang := nation
	var m := {"bey_1": 0, "asker_1": 0, "bey_0": 0, "bey_2": 1, "asker_0": 1, "bey_3": 1, "bey_4": 2, "v_turk_old_ok": 2, "bey_5": 3, "bey_6": 3, "asker_6": 3, "asker_3": 4, "asker_9": 0, "v_turk_old_kill": 0, "bey_7": 0}
	if not m.has(line):
		return ""
	if lang == "el":
		return "biz_%d" % [0, 1, 2, 3, 4][int(m[line])]
	var key := "sav_%s_%d" % [lang, int(m[line])]
	# bu millet için savaş sözü kaydı yoksa sessiz geç (yanlış dilde bağırmasın)
	if not ResourceLoader.exists("res://assets/audio/%s.wav" % key) and not ResourceLoader.exists("res://assets/audio/%s.ogg" % key):
		return ""
	return key


## Her milletin kendi tarihî birlik adları (aynı güç/fiyat, kendi adı ve kıyafeti)
const ROSTER_KEYS := ["yaya", "baltaci", "mizrakli", "teberdar", "gurzlu", "okcu", "atli", "atli_okcu", "sipahi",
	"tufekci", "cakmakli", "nizam", "suvari", "topcu", "balyemez", "sahra_topu"]
const NO_HBOW := ["en", "de", "es", "fr", "it", "sr"]
const UNIT_BASE := {"yaya": "Piyade", "baltaci": "Baltalı", "mizrakli": "Mızraklı", "teberdar": "Teberli muhafız", "gurzlu": "Zırhlı piyade",
	"okcu": "Okçu", "atli": "Hafif atlı", "atli_okcu": "Atlı okçu", "sipahi": "Ağır süvari", "tufekci": "Arkebüzcü",
	"cakmakli": "Tüfekçi (musket)", "nizam": "Hat piyadesi", "suvari": "Süvari", "topcu": "Top", "balyemez": "Ağır top", "sahra_topu": "Sahra topu"}
const UNIT_NAMES := {
	"en": {"yaya": "Man-at-arms", "mizrakli": "Billman", "okcu": "Longbow okçusu", "atli": "Hobelar (hafif atlı)", "gurzlu": "Zırhlı şövalye piyadesi",
		"sipahi": "İngiliz şövalyesi", "teberdar": "Teberli muhafız", "cakmakli": "Redcoat tüfekçisi", "nizam": "Redcoat hat piyadesi", "suvari": "Dragon süvarisi"},
	"de": {"yaya": "Landsknecht", "mizrakli": "Pikenier", "okcu": "Armbruster (arbaletçi)", "atli": "Atlı sergeant", "gurzlu": "Doppelsöldner",
		"sipahi": "Töton şövalyesi", "teberdar": "Hellebardier", "tufekci": "Hakenbüchse tüfekçisi", "cakmakli": "Musketier", "nizam": "Prusya hat piyadesi", "suvari": "Kürasiyer"},
	"es": {"yaya": "Almogàver", "mizrakli": "Pikero", "okcu": "Ballestero (arbaletçi)", "atli": "Jinete (hafif atlı)", "gurzlu": "Rodelero",
		"sipahi": "Caballero", "teberdar": "Alabardero", "tufekci": "Arcabucero", "cakmakli": "Mosquetero (Tercio)", "nizam": "İspanyol hat piyadesi", "suvari": "Dragon"},
	"ru": {"yaya": "Druzhina piyadesi", "atli": "Druzhina atlısı", "atli_okcu": "Kazak atlı okçu", "gurzlu": "Boyar muhafızı",
		"sipahi": "Boyar süvarisi", "teberdar": "Berdiş strelets", "tufekci": "Strelets tüfekçisi", "cakmakli": "Rus musketçisi", "nizam": "Rus hat piyadesi", "suvari": "Kazak süvarisi"},
	"pl": {"atli_okcu": "Tatar atlı okçu", "sipahi": "Kanatlı Hussar", "teberdar": "Haydut teberdar", "tufekci": "Hajduk tüfekçisi", "cakmakli": "Leh musketçisi", "suvari": "Uhlan"},
	"el": {"yaya": "Skutatos", "baltaci": "Varang muhafızı", "okcu": "Toksotes (okçu)", "atli": "Trapezites (hafif atlı)", "sipahi": "Katafrakt", "gurzlu": "Zırhlı Bizans piyadesi"},
	"it": {"yaya": "Fante", "mizrakli": "Picchiere", "okcu": "Cenevizli arbaletçi", "gurzlu": "Condottiero piyadesi", "sipahi": "Condottiero şövalyesi",
		"teberdar": "Alabardiere", "tufekci": "Archibugiere", "cakmakli": "Moschettiere"},
	"fr": {"yaya": "Sergent", "okcu": "Arbaletçi", "sipahi": "Chevalier (şövalye)", "tufekci": "Arkebüzcü", "cakmakli": "Fusilier", "suvari": "Kürasiyer"},
	"ar": {"atli": "Bedevi atlı", "atli_okcu": "Memlük atlı okçusu", "gurzlu": "Halka muhafızı", "sipahi": "Memlük süvarisi", "tufekci": "Tüfekli", "nizam": "Nizam askeri"},
	"fa": {"atli_okcu": "Moğol atlı okçusu", "sipahi": "Kızılbaş süvarisi", "tufekci": "Tüfengçi", "nizam": "Nizam askeri"},
	"hu": {"atli": "Hussar", "atli_okcu": "Kuman atlı okçusu", "sipahi": "Macar şövalyesi", "tufekci": "Kara Ordu tüfekçisi"},
	"sr": {"sipahi": "Sırp şövalyesi", "atli": "Hafif atlı"},
	"bg": {"sipahi": "Boyar süvarisi", "atli_okcu": "Kuman atlı okçusu"},
	"hy": {"sipahi": "Ermeni şövalyesi", "atli": "Kilikya atlısı"},
	"ka": {"sipahi": "Monaspa süvarisi", "atli_okcu": "Kıpçak atlı okçusu"},
}


static func unit_name(nat: String, key: String) -> String:
	if nat == "tr" or nat == "":
		return str(UNITS.get(key, UNITS.yaya)[3])
	return str(UNIT_NAMES.get(nat, {}).get(key, UNIT_BASE.get(key, UNITS.get(key, UNITS.yaya)[3])))


## Milletin alabileceği birlikler (Türkmen: Osmanlı birlikleri, diğerleri kendi tarihî birlikleri)
static func roster(nat: String) -> Array:
	if nat == "tr" or nat == "":
		return ORDER.filter(func(k): return k != "mancinik")
	var r: Array = ROSTER_KEYS.duplicate()
	if nat in NO_HBOW:
		r.erase("atli_okcu")
	return r



## Oyuncunun kendi devletinin adı (Kayı Obası yalnız Türkmen için)
const NATION_ADJ := {"el": "Bizanslı", "it": "Venedikli", "fr": "Fransız", "ar": "Arap", "fa": "İran", "hu": "Macar", "sr": "Sırp",
	"bg": "Bulgar", "hy": "Ermeni", "ka": "Gürcü", "en": "İngiliz", "de": "Alman", "es": "İspanyol", "ru": "Rus", "pl": "Leh"}
const NATION_COLOR := {"tr": "#c0392b", "el": "#8e44ad", "it": "#16a085", "fr": "#2e86de", "ar": "#218c74", "fa": "#00a8ff",
	"hu": "#e1b12c", "sr": "#b33939", "bg": "#4cd137", "hy": "#e84118", "ka": "#ff9f43", "en": "#d63031", "de": "#2d3436", "es": "#fdcb6e", "ru": "#0984e3", "pl": "#ff7675"}


static func player_realm_name(nat: String, hero: String, cities: int) -> String:
	if nat == "tr" or nat == "":
		return "Türk Beyliği" if cities < 6 else "%s Beyliği" % hero
	var adj: String = str(NATION_ADJ.get(nat, ""))
	if cities >= 6:
		return "%s %s Krallığı" % [hero, adj]
	return "%s İsyancıları" % adj



## Kahramanın yakın dövüş silahları (sandıkta saklanır, biri kuşanılır)
## ad, fiyat, görünüm, hasar çarpanı, menzil, bir savuruşta vurulan düşman
const HERO_WEAPONS := {
	"kilic":  ["Kılıç", 0, "saber", 1.0, 3.9, 2],
	"mizrak": ["Mızrak (kargı)", 70, "spear", 1.1, 5.2, 1],
	"balta":  ["Savaş baltası", 80, "axe", 1.25, 3.6, 2],
	"gurz":   ["Gürz", 90, "mace", 1.35, 3.4, 1],
	"teber":  ["Teber", 120, "halberd", 1.4, 4.5, 2],
}

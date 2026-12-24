extends RefCounted
## Ortak arayüz stili: sıcak krem yazılar, koyu şeffaf paneller, ince altın çerçeve.

const CREAM := Color(0.98, 0.94, 0.86)
const GOLD := Color(0.93, 0.74, 0.38)
const INK := Color(0.09, 0.06, 0.04)
static var _font: Font
## İngilizce: menülerde, savaş ekranında ve harita düğmelerinde
const EN := {
	"HİKÂYE": "STORY",
	"SAVAŞ MODU": "BATTLE MODE",
	"AYARLAR": "SETTINGS",
	"KILIÇ, TAHT VE SANCAK · 1299-1850": "SWORD, THRONE AND BANNER · 1299-1850",
	"DOĞU'NUN İMPARATORLUKLARI · 1299-1850": "EMPIRES OF THE EAST · 1299-1850",
	"SEFERE DEVAM ET": "CONTINUE CAMPAIGN",
	"SEFER HARİTASI · 1299": "CAMPAIGN MAP · 1299",
	"YENİ SEFER": "NEW CAMPAIGN",
	"GERİ": "BACK",
	"Müzik": "Music",
	"Ses efektleri": "Sound effects",
	"Grafik kalitesi": "Graphics quality",
	"DÜŞÜK": "LOW",
	"ORTA": "MEDIUM",
	"YÜKSEK": "HIGH",
	"KAYDET VE DÖN": "SAVE AND RETURN",
	"Kalite değişikliği bir sonraki oyunda uygulanır.": "Quality change applies next game.",
	"Dil": "Language",
	"SALDIR": "ATTACK",
	"SAVUN": "DEFEND",
	"BENİ TAKİP ET": "FOLLOW ME",
	"OK AT": "LOOSE ARROWS",
	"KILIÇLA SALDIR": "MELEE ATTACK",
	"GERİ ÇEKİL": "RETREAT",
	"HÜCUM!": "CHARGE!",
	"SİPERDE KAL": "HOLD TRENCH",
	"ATEŞ SERBEST": "FIRE AT WILL",
	"SÜNGÜ HÜCUMU": "BAYONET CHARGE",
	"SİPERE DÖN": "BACK TO TRENCH",
	"HEPSİ": "ALL",
	"ATLILAR": "CAVALRY",
	"KILIÇLILAR": "SWORDSMEN",
	"MIZRAKLILAR": "SPEARMEN",
	"OKÇULAR": "ARCHERS",
	"KILIÇ": "SWORD",
	"SİLAH: KILIÇ": "WEAPON: SWORD",
	"SİLAH: ": "WEAPON: ",
	"SİLAH: YAY": "WEAPON: BOW",
	"SİLAH: TÜFEK": "WEAPON: MUSKET",
	"KONTROLÜ AL": "TAKE CONTROL",
	"SEFER HARİTASINA DÖN": "BACK TO CAMPAIGN MAP",
	"ANA MENÜ": "MAIN MENU",
	"KAHRAMAN": "HERO",
	"MENÜ": "MENU",
	"DEVAM": "CONTINUE",
	"KAPAT": "CLOSE",
	"ASKER TOPLA": "RECRUIT",
	"PAZAR": "MARKET",
	"DİNLEN (3 gün)": "REST (3 days)",
	"HÜKÜMDARLA GÖRÜŞ": "MEET THE RULER",
	"AYRIL": "LEAVE",
	"Haber sor": "Ask for news",
	"LİMAN: GEMİ KİRALA": "PORT: HIRE A SHIP",
	"SAVAŞA KATIL": "JOIN BATTLE",
	"İZLE (yapay zekâ savaşsın)": "WATCH (AI fights)",
	"SONUCU HESAPLA": "AUTO-RESOLVE",
	"SAVAŞ": "FIGHT",
	"UZAKLAŞ": "GET AWAY",
	"YOLA ÇIK": "SET OUT",
	"Adın:": "Your name:",
	"Milletin:": "Your people:",
	"KENDİ DEVLETİNİ KUR": "FOUND YOUR OWN REALM",
	"HABERLER": "NEWS",
	"ZAFER": "VICTORY",
	"BOZGUN": "DEFEAT",
	"ORDUYA KAT": "JOIN MY ARMY",
	"FİDYE İSTE": "RANSOM",
	"SERBEST BIRAK": "SET FREE",
	"YAĞMALA": "PLUNDER",
	"ŞEHRİ KORU": "SPARE THE CITY",
	"1. OYUNCU: ORDUNU KUR": "PLAYER 1: BUILD YOUR ARMY",
	"SIRA ARKADAŞINDA": "FRIEND'S TURN",
	"SAVAŞA BAŞLA": "START BATTLE",
	"İZLE": "WATCH",
	"Altın": "Gold",
	"Çağ": "Era",
	"Arazi": "Terrain",
	"Zaman": "Time",
	"Gündüz": "Day",
	"Gece": "Night",
	"Yeşil ova": "Green plain",
	"Bozkır": "Steppe",
	"Karlı": "Snow",
	"Çöl": "Desert",
	"Sahil": "Coast",
	"Arkadaşının milleti": "Friend's people",
	"MÜTTEFİK ORDULARINI ÇAĞIR": "CALL ALLIED ARMIES",
	"TEKLİF": "OFFER",
	"GEMİ KİRALA": "HIRE A SHIP"
}


const ENS = preload("res://scripts/ui/en_strings.gd")
static var _cache := {}
static var _tpl: Array = []          # [RegEx, İngilizce kalıp]


static func is_en() -> bool:
	var gs = Engine.get_main_loop().root.get_node_or_null("/root/GameState") if Engine.get_main_loop() else null
	return gs != null and str(gs.settings.get("lang", "tr")) == "en"


static func tr_(t: String) -> String:
	if t == "" or not is_en():
		return t
	if _cache.has(t):
		return _cache[t]
	var r := _tr_full(t)
	if _cache.size() > 4000:
		_cache.clear()
	_cache[t] = r
	return r


static func _tr_full(t: String) -> String:
	if EN.has(t):
		return str(EN[t])
	if ENS.T.has(t):
		return str(ENS.T[t])
	# %s / %d kalıpları
	if _tpl.is_empty():
		_build_tpl()
	for e in _tpl:
		var m: RegExMatch = (e[0] as RegEx).search(t)
		if m:
			var en: String = e[1]
			var out := ""
			var gi := 1
			var i := 0
			while i < en.length():
				var ch := en[i]
				if ch == "%" and i + 1 < en.length():
					var nx := en[i + 1]
					if nx == "%":
						out += "%"; i += 2; continue
					var j := i + 1
					while j < en.length() and not (en[j] in ["s", "d", "f"]):
						j += 1
					var cap := m.get_string(gi) if gi <= m.get_group_count() else ""
					out += _tr_piece(cap) if en[j] == "s" else cap
					gi += 1
					i = j + 1
					continue
				out += ch
				i += 1
			return out
	# çok satırlı metin: satır satır
	if t.contains("\n"):
		var parts := t.split("\n")
		var ok := false
		var outp: Array = []
		for p in parts:
			var tp := _tr_full(p)
			if tp != p: ok = true
			outp.append(tp)
		if ok:
			return "\n".join(outp)
	return _tr_piece(t)


## Kalıba uymayan parça: "Akıncı 6 · Kılıçlı 8" gibi listeleri kelime kelime çevir
static func _tr_piece(t: String) -> String:
	if EN.has(t):
		return str(EN[t])
	if ENS.T.has(t):
		return str(ENS.T[t])
	for sep in ["   ·   ", " · ", ", "]:
		if t.contains(sep):
			var ps := t.split(sep)
			var o: Array = []
			for p in ps:
				o.append(_tr_piece(p))
			return sep.join(o)
	var rx := RegEx.create_from_string("^(.*?) (\\d+)$")
	var mm := rx.search(t)
	if mm:
		var nm := mm.get_string(1)
		var tn := _tr_piece(nm)
		if tn != nm:
			return tn + " " + mm.get_string(2)
	return t


static func _build_tpl() -> void:
	for k in ENS.T:
		var key: String = k
		if not key.contains("%"):
			continue
		var rx := "^"
		var i := 0
		while i < key.length():
			var ch := key[i]
			if ch == "%" and i + 1 < key.length():
				if key[i + 1] == "%":
					rx += "%"; i += 2; continue
				var j := i + 1
				while j < key.length() and not (key[j] in ["s", "d", "f"]):
					j += 1
				rx += "(.*?)" if key[j] == "s" else "(-?[0-9.]+)"
				i = j + 1
				continue
			if ch in [".", "(", ")", "[", "]", "+", "*", "?", "^", "$", "|", "{", "}", "\\"]:
				rx += "\\" + ch
			elif ch == "\n":
				rx += "\\n"
			else:
				rx += ch
			i += 1
		rx += "$"
		var re := RegEx.new()
		if re.compile(rx) == OK:
			_tpl.append([re, ENS.T[k]])
	# uzun kalıplar önce (daha özgül)
	_tpl.sort_custom(func(a, b): return (a[0] as RegEx).get_pattern().length() > (b[0] as RegEx).get_pattern().length())


static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/Cinzel.ttf")
	return _font


static func label(text: String, size: int, col: Color, shadow := false, serif := false) -> Label:
	var l := Label.new()
	l.text = tr_(text)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if serif or size >= 36:
		l.add_theme_font_override("font", font())
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 18; s.content_margin_right = 18
	s.content_margin_top = 8; s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 8
	return s


static func button(text: String, size: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = tr_(text)
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.65))
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_stylebox_override("normal", _box(Color(0.1, 0.07, 0.05, 0.62), Color(0.93, 0.74, 0.38, 0.55)))
	b.add_theme_stylebox_override("hover", _box(Color(0.16, 0.1, 0.06, 0.75), GOLD))
	b.add_theme_stylebox_override("pressed", _box(Color(0.25, 0.15, 0.08, 0.85), GOLD))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


static func dim_panel() -> Control:
	var c := ColorRect.new()
	c.color = Color(0.05, 0.035, 0.02, 0.55)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c

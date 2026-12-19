extends Node
## Dil desteği: Türkçe (varsayılan) ve İngilizce.
## Bütün yazılar Türkçe yazılır; İngilizce karşılıkları scripts/data/lang_en.gd içindedir.
## Godot'un çeviri sistemi (tr()) kullanılır: dil değişince menü yeniden kurulur.

const LANGS := ["tr", "en"]
const LANG_NAMES := {"tr": "Türkçe", "en": "English"}


var _en: Translation


func _ready() -> void:
	ProjectSettings.set_setting("internationalization/locale/fallback", "tr")
	var t := Translation.new()
	_en = t
	t.locale = "en"
	for k in LangEN.EN.keys():
		t.add_message(k, LangEN.EN[k])
	apply()


## Kayıttaki dili uygular. İlk açılışta telefonun dili Türkçe değilse İngilizce seçilir.
func apply() -> void:
	var lang := str(GameState.settings.get("language", ""))
	if lang == "" or not lang in LANGS:
		lang = "en" if GameState.is_desktop() else "tr"   # bilgisayar sürümü İngilizce, telefon Türkçe açılır
		GameState.settings["language"] = lang
	_use(lang)


## İngilizce çeviri yalnızca İngilizce seçiliyken yüklü kalır; Türkçe seçilince
## tamamen kaldırılır (yoksa Godot yedek dil olarak yine İngilizceyi gösterir).
func _use(lang: String) -> void:
	if TranslationServer.has_method("remove_translation"):
		TranslationServer.remove_translation(_en)
	if lang == "en":
		TranslationServer.add_translation(_en)
	TranslationServer.set_locale(lang)


func set_language(lang: String) -> void:
	GameState.settings["language"] = lang
	GameState.save_game()
	_use(lang)


func current() -> String:
	return str(GameState.settings.get("language", "tr"))

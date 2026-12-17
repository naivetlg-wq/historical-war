extends Node
## Dil desteği: Türkçe (varsayılan) ve İngilizce.
## Bütün yazılar Türkçe yazılır; İngilizce karşılıkları scripts/data/lang_en.gd içindedir.
## Godot'un çeviri sistemi (tr()) kullanılır: dil değişince menü yeniden kurulur.

const LANGS := ["tr", "en"]
const LANG_NAMES := {"tr": "Türkçe", "en": "English"}


func _ready() -> void:
	var t := Translation.new()
	t.locale = "en"
	for k in LangEN.EN.keys():
		t.add_message(k, LangEN.EN[k])
	TranslationServer.add_translation(t)
	apply()


## Kayıttaki dili uygular. İlk açılışta telefonun dili Türkçe değilse İngilizce seçilir.
func apply() -> void:
	var lang := str(GameState.settings.get("language", ""))
	if lang == "" or not lang in LANGS:
		lang = "tr" if OS.get_locale_language() == "tr" else "en"
		GameState.settings["language"] = lang
	TranslationServer.set_locale(lang)


func set_language(lang: String) -> void:
	GameState.settings["language"] = lang
	GameState.save_game()
	TranslationServer.set_locale(lang)


func current() -> String:
	return str(GameState.settings.get("language", "tr"))

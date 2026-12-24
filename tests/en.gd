extends Node
const UI := preload("res://scripts/ui/ui_style.gd")
func _ready():
	GameState.settings.lang = "en"
	for t in ["SAVAŞA BAŞLA", "%s Bey   ·   Altın %d   ·   Erzak %d\nOrdu %d/%d: %s" % ["Edward", 999, 40, 24, 500, "Akıncı 6 · Kılıçlı 8 · Mızraklı 4"], "Longbow okçusu (20)  ×5" , "1299 · İlkbahar · Gün 3", "Tahmini kazanma şansı: %75", "“Hoş geldin dostum! Sana nasıl yardım edebilirim?”", "İKNA: Kapıları aç, kan dökülmesin (%40)", "Kalan altın: 300 / 1000   ·   Asker: 22"]:
		print(UI.tr_(t))
	get_tree().quit()

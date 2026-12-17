class_name StyleDatabase
extends RefCounted
## Asker görünüm kitleri. Her kit bir ordunun renklerini ve 4 kademesini tanımlar:
##   0 = hafif asker / acemi, 1 = piyade, 2 = ağır zırhlı veya atlı, 3 = komutan.
## Humanoid, "kit:kademe" biçimindeki outfit adından modeli kurar.
##
## torso : tunic | robe | kaftan | mail | lamellar | plate | segmentata | linen | coat | buff | fur
## lower : trousers | skirt | robe
## helmet: none | hood | fur_cap | spangen | turban | turban_helm | kizilbas | chinese | sasanian
##         | galea | galea_cross | montefortino | winged | nasal | kettle | great_helm | bascinet
##         | morion | tricorne | bicorne | shako | bearskin | mitre | plumed_hat | chichak | bork | kavuk
## shield: none | round | kite | scutum | oval | heater
## weapons (NPC): sword | saber | spear | pike | halberd | zweihander | mace | axe | ji | musket | bow | crossbow | javelin

const KITS := {
	# ------------------------------------------------------------ Türkler
	"turk_ancient": {
		"main": [Color(0.5, 0.15, 0.1), Color(0.4, 0.3, 0.18), Color(0.2, 0.3, 0.45)], "accent": [Color(0.7, 0.55, 0.28), Color(0.3, 0.2, 0.12)],
		"hose": [Color(0.3, 0.22, 0.14)], "boot": Color(0.2, 0.12, 0.07), "beard": 0.7, "horse": [Color(0.35, 0.22, 0.12), Color(0.55, 0.45, 0.35), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "kaftan", "lower": "trousers", "helmet": "fur_cap", "shield": "none", "weapons": ["saber", "spear", "axe"]},
			{"torso": "kaftan", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["saber", "spear"]},
			{"torso": "lamellar", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["spear", "saber"], "armor": Color(0.42, 0.42, 0.44)},
			{"torso": "lamellar", "lower": "trousers", "helmet": "spangen_gold", "shield": "round", "cape": Color(0.15, 0.25, 0.45), "weapons": ["saber"], "armor": Color(0.6, 0.5, 0.3)},
		],
	},
	"turk_medieval": {
		"main": [Color(0.5, 0.12, 0.08), Color(0.15, 0.3, 0.3), Color(0.45, 0.35, 0.2)], "accent": [Color(0.75, 0.6, 0.3), Color(0.9, 0.88, 0.8)],
		"hose": [Color(0.3, 0.2, 0.14)], "boot": Color(0.35, 0.18, 0.08), "beard": 0.8, "horse": [Color(0.35, 0.22, 0.12), Color(0.85, 0.82, 0.78), Color(0.2, 0.15, 0.1)],
		"tiers": [
			{"torso": "kaftan", "lower": "trousers", "helmet": "turban", "shield": "none", "weapons": ["saber", "spear"]},
			{"torso": "kaftan", "lower": "trousers", "helmet": "turban_helm", "shield": "round", "weapons": ["saber", "mace"]},
			{"torso": "mail", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["spear", "mace", "saber"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "lamellar", "lower": "robe", "helmet": "turban_helm", "shield": "round", "cape": Color(0.1, 0.35, 0.3), "weapons": ["saber", "mace"], "armor": Color(0.6, 0.5, 0.3)},
		],
	},
	"ghaznavid": {
		"main": [Color(0.55, 0.45, 0.25), Color(0.25, 0.35, 0.2)], "accent": [Color(0.8, 0.7, 0.4), Color(0.5, 0.1, 0.08)],
		"hose": [Color(0.3, 0.25, 0.18)], "boot": Color(0.3, 0.18, 0.1), "beard": 0.8, "horse": [Color(0.5, 0.35, 0.2), Color(0.25, 0.18, 0.12)],
		"tiers": [
			{"torso": "robe", "lower": "robe", "helmet": "turban", "shield": "none", "weapons": ["spear", "saber"]},
			{"torso": "mail", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["saber", "spear"]},
			{"torso": "lamellar", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["mace", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "lamellar", "lower": "robe", "helmet": "turban_helm", "shield": "round", "cape": Color(0.15, 0.4, 0.2), "weapons": ["saber"], "armor": Color(0.65, 0.55, 0.3)},
		],
	},
	"magyar": {
		"main": [Color(0.3, 0.35, 0.25), Color(0.45, 0.3, 0.18)], "accent": [Color(0.6, 0.15, 0.1)],
		"hose": [Color(0.3, 0.25, 0.18)], "boot": Color(0.25, 0.15, 0.08), "beard": 0.7, "horse": [Color(0.4, 0.3, 0.18), Color(0.2, 0.15, 0.1)],
		"tiers": [
			{"torso": "kaftan", "lower": "trousers", "helmet": "fur_cap", "shield": "none", "weapons": ["saber", "axe"]},
			{"torso": "kaftan", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["saber", "spear"]},
			{"torso": "lamellar", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["saber", "spear"], "armor": Color(0.42, 0.42, 0.44)},
			{"torso": "lamellar", "lower": "trousers", "helmet": "spangen_gold", "shield": "round", "cape": Color(0.5, 0.1, 0.08), "weapons": ["saber"], "armor": Color(0.6, 0.5, 0.3)},
		],
	},
	# ------------------------------------------------------------ Çin / Pers / Bizans
	"chinese": {
		"main": [Color(0.55, 0.1, 0.08), Color(0.15, 0.12, 0.1)], "accent": [Color(0.1, 0.08, 0.07), Color(0.7, 0.55, 0.25)],
		"hose": [Color(0.2, 0.15, 0.12)], "boot": Color(0.12, 0.08, 0.06), "beard": 0.4, "skin": [Color(0.86, 0.72, 0.55), Color(0.8, 0.65, 0.5)],
		"horse": [Color(0.3, 0.2, 0.12), Color(0.6, 0.55, 0.5)],
		"tiers": [
			{"torso": "robe", "lower": "robe", "helmet": "hood", "shield": "none", "weapons": ["ji", "spear"]},
			{"torso": "lamellar", "lower": "robe", "helmet": "chinese", "shield": "oval", "weapons": ["ji", "sword"], "armor": Color(0.2, 0.18, 0.16)},
			{"torso": "lamellar", "lower": "robe", "helmet": "chinese", "shield": "none", "weapons": ["ji", "zweihander"], "armor": Color(0.35, 0.35, 0.37)},
			{"torso": "lamellar", "lower": "robe", "helmet": "chinese", "shield": "none", "cape": Color(0.6, 0.08, 0.06), "weapons": ["sword"], "armor": Color(0.6, 0.48, 0.25)},
		],
	},
	"chinese_tang": {
		"main": [Color(0.6, 0.45, 0.2), Color(0.5, 0.1, 0.08)], "accent": [Color(0.2, 0.3, 0.45), Color(0.8, 0.65, 0.3)],
		"hose": [Color(0.25, 0.2, 0.15)], "boot": Color(0.12, 0.08, 0.06), "beard": 0.4, "skin": [Color(0.86, 0.72, 0.55), Color(0.8, 0.65, 0.5)],
		"horse": [Color(0.35, 0.22, 0.12), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "robe", "lower": "robe", "helmet": "hood", "shield": "none", "weapons": ["spear", "ji"]},
			{"torso": "lamellar", "lower": "robe", "helmet": "chinese", "shield": "round", "weapons": ["sword", "spear"], "armor": Color(0.5, 0.4, 0.25)},
			{"torso": "lamellar", "lower": "robe", "helmet": "chinese", "shield": "none", "weapons": ["ji"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "lamellar", "lower": "robe", "helmet": "chinese", "shield": "none", "cape": Color(0.55, 0.08, 0.06), "weapons": ["sword"], "armor": Color(0.7, 0.55, 0.28)},
		],
	},
	"sasanian": {
		"main": [Color(0.45, 0.12, 0.25), Color(0.6, 0.45, 0.2), Color(0.2, 0.25, 0.4)], "accent": [Color(0.8, 0.65, 0.3), Color(0.15, 0.3, 0.2)],
		"hose": [Color(0.35, 0.2, 0.25)], "boot": Color(0.25, 0.15, 0.1), "beard": 0.95, "horse": [Color(0.35, 0.25, 0.18), Color(0.8, 0.78, 0.72)],
		"tiers": [
			{"torso": "robe", "lower": "trousers", "helmet": "hood", "shield": "oval", "weapons": ["spear", "sword"]},
			{"torso": "mail", "lower": "trousers", "helmet": "sasanian", "shield": "round", "weapons": ["sword", "spear", "mace"]},
			{"torso": "mail", "lower": "trousers", "helmet": "sasanian", "shield": "none", "weapons": ["spear", "mace"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "lamellar", "lower": "trousers", "helmet": "sasanian", "shield": "round", "cape": Color(0.45, 0.1, 0.25), "weapons": ["sword"], "armor": Color(0.68, 0.55, 0.28)},
		],
	},
	"safavid": {
		"main": [Color(0.55, 0.12, 0.1), Color(0.2, 0.3, 0.25), Color(0.5, 0.4, 0.2)], "accent": [Color(0.85, 0.82, 0.75), Color(0.7, 0.55, 0.25)],
		"hose": [Color(0.3, 0.22, 0.15)], "boot": Color(0.4, 0.15, 0.08), "beard": 0.95, "horse": [Color(0.4, 0.28, 0.16), Color(0.2, 0.15, 0.1)],
		"tiers": [
			{"torso": "kaftan", "lower": "trousers", "helmet": "kizilbas", "shield": "none", "weapons": ["saber", "spear"]},
			{"torso": "kaftan", "lower": "trousers", "helmet": "kizilbas", "shield": "round", "weapons": ["saber", "axe"]},
			{"torso": "mail", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["saber", "mace"], "armor": Color(0.48, 0.48, 0.5)},
			{"torso": "lamellar", "lower": "robe", "helmet": "kizilbas", "shield": "round", "cape": Color(0.55, 0.1, 0.08), "weapons": ["saber"], "armor": Color(0.65, 0.55, 0.3)},
		],
	},
	"byzantine": {
		"main": [Color(0.55, 0.1, 0.1), Color(0.2, 0.25, 0.45), Color(0.6, 0.5, 0.3)], "accent": [Color(0.75, 0.6, 0.3), Color(0.9, 0.88, 0.8)],
		"hose": [Color(0.3, 0.25, 0.2)], "boot": Color(0.25, 0.15, 0.08), "beard": 0.8, "horse": [Color(0.35, 0.25, 0.15), Color(0.85, 0.82, 0.78)],
		"tiers": [
			{"torso": "tunic", "lower": "trousers", "helmet": "hood", "shield": "oval", "weapons": ["spear", "sword"]},
			{"torso": "lamellar", "lower": "skirt", "helmet": "spangen", "shield": "kite", "weapons": ["spear", "sword"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "lamellar", "lower": "skirt", "helmet": "spangen", "shield": "kite", "weapons": ["mace", "spear"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "lamellar", "lower": "skirt", "helmet": "spangen_gold", "shield": "round", "cape": Color(0.5, 0.06, 0.15), "weapons": ["sword"], "armor": Color(0.7, 0.58, 0.3)},
		],
	},
	# ------------------------------------------------------------ Araplar
	"arab_ancient": {
		"main": [Color(0.82, 0.78, 0.66), Color(0.55, 0.42, 0.28), Color(0.3, 0.25, 0.2)], "accent": [Color(0.55, 0.12, 0.1), Color(0.25, 0.2, 0.15)],
		"hose": [Color(0.7, 0.65, 0.55)], "boot": Color(0.4, 0.28, 0.16), "beard": 0.9, "skin": [Color(0.72, 0.53, 0.4), Color(0.66, 0.48, 0.35)],
		"horse": [Color(0.7, 0.62, 0.5), Color(0.35, 0.22, 0.12)],
		"tiers": [
			{"torso": "robe", "lower": "robe", "helmet": "turban", "shield": "round", "weapons": ["spear", "sword"]},
			{"torso": "robe", "lower": "robe", "helmet": "turban", "shield": "none", "weapons": ["sword", "spear"]},
			{"torso": "mail", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["spear", "sword"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "robe", "helmet": "turban", "shield": "round", "cape": Color(0.15, 0.12, 0.15), "weapons": ["sword"], "armor": Color(0.55, 0.5, 0.4)},
		],
	},
	"arab_medieval": {
		"main": [Color(0.85, 0.82, 0.75), Color(0.15, 0.3, 0.2), Color(0.12, 0.12, 0.12)], "accent": [Color(0.75, 0.6, 0.3), Color(0.12, 0.35, 0.2)],
		"hose": [Color(0.75, 0.7, 0.6)], "boot": Color(0.35, 0.22, 0.12), "beard": 0.95, "skin": [Color(0.74, 0.55, 0.42), Color(0.68, 0.5, 0.37)],
		"horse": [Color(0.85, 0.82, 0.78), Color(0.35, 0.22, 0.12), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "mail", "lower": "robe", "helmet": "turban", "shield": "round", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["spear", "saber"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "lamellar", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["saber", "mace"], "armor": Color(0.55, 0.48, 0.3)},
			{"torso": "lamellar", "lower": "robe", "helmet": "turban_helm", "shield": "round", "cape": Color(0.1, 0.3, 0.18), "weapons": ["saber"], "armor": Color(0.7, 0.58, 0.3)},
		],
	},
	"umayyad": {
		"main": [Color(0.85, 0.82, 0.75), Color(0.6, 0.5, 0.35)], "accent": [Color(0.12, 0.12, 0.12), Color(0.7, 0.55, 0.25)],
		"hose": [Color(0.75, 0.7, 0.6)], "boot": Color(0.35, 0.22, 0.12), "beard": 0.95, "skin": [Color(0.74, 0.55, 0.42)],
		"horse": [Color(0.85, 0.82, 0.78), Color(0.35, 0.22, 0.12)],
		"tiers": [
			{"torso": "robe", "lower": "robe", "helmet": "turban", "shield": "round", "weapons": ["spear", "sword"]},
			{"torso": "mail", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "robe", "helmet": "turban_helm", "shield": "round", "weapons": ["spear", "mace"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "lamellar", "lower": "robe", "helmet": "turban_helm", "shield": "round", "cape": Color(0.95, 0.95, 0.92), "weapons": ["sword"], "armor": Color(0.65, 0.55, 0.3)},
		],
	},
	"arab_modern": {
		"main": [Color(0.8, 0.76, 0.66), Color(0.5, 0.38, 0.25), Color(0.3, 0.3, 0.32)], "accent": [Color(0.6, 0.12, 0.1), Color(0.8, 0.7, 0.4)],
		"hose": [Color(0.72, 0.68, 0.6)], "boot": Color(0.75, 0.6, 0.3), "beard": 0.9, "skin": [Color(0.7, 0.52, 0.38), Color(0.6, 0.44, 0.32)],
		"horse": [Color(0.85, 0.82, 0.78), Color(0.3, 0.2, 0.12)],
		"tiers": [
			{"torso": "robe", "lower": "robe", "helmet": "turban", "shield": "none", "weapons": ["musket", "saber"]},
			{"torso": "kaftan", "lower": "robe", "helmet": "turban", "shield": "none", "weapons": ["musket", "saber"]},
			{"torso": "kaftan", "lower": "robe", "helmet": "turban", "shield": "none", "weapons": ["saber", "spear"]},
			{"torso": "kaftan", "lower": "robe", "helmet": "turban", "shield": "none", "cape": Color(0.9, 0.88, 0.82), "weapons": ["saber"]},
		],
	},
	# ------------------------------------------------------------ Kelt / Galya / Cermen / Roma
	"gaul": {
		"main": [Color(0.35, 0.45, 0.2), Color(0.55, 0.2, 0.12), Color(0.5, 0.42, 0.25)], "accent": [Color(0.7, 0.55, 0.2), Color(0.25, 0.2, 0.3)],
		"hose": [Color(0.55, 0.35, 0.15), Color(0.3, 0.4, 0.25)], "hose_check": true, "boot": Color(0.3, 0.2, 0.1), "beard": 0.85,
		"hair": [Color(0.55, 0.38, 0.18), Color(0.35, 0.22, 0.1), Color(0.7, 0.55, 0.3)], "horse": [Color(0.4, 0.28, 0.16), Color(0.25, 0.18, 0.12)],
		"tiers": [
			{"torso": "tunic", "lower": "trousers", "helmet": "none", "shield": "oval", "weapons": ["sword", "spear", "axe"]},
			{"torso": "mail", "lower": "trousers", "helmet": "montefortino", "shield": "oval", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "trousers", "helmet": "montefortino", "shield": "oval", "weapons": ["spear", "sword"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "mail", "lower": "trousers", "helmet": "winged", "shield": "oval", "cape": Color(0.5, 0.12, 0.1), "weapons": ["sword"], "armor": Color(0.6, 0.55, 0.45)},
		],
	},
	"briton": {
		"main": [Color(0.3, 0.35, 0.5), Color(0.45, 0.35, 0.2), Color(0.35, 0.4, 0.25)], "accent": [Color(0.6, 0.45, 0.2), Color(0.5, 0.12, 0.1)],
		"hose": [Color(0.45, 0.3, 0.15), Color(0.25, 0.3, 0.4)], "hose_check": true, "boot": Color(0.3, 0.2, 0.1), "beard": 0.85,
		"hair": [Color(0.6, 0.35, 0.15), Color(0.35, 0.22, 0.1), Color(0.75, 0.6, 0.35)], "horse": [Color(0.4, 0.28, 0.16), Color(0.25, 0.18, 0.12)],
		"tiers": [
			{"torso": "tunic", "lower": "trousers", "helmet": "none", "shield": "oval", "weapons": ["spear", "sword"]},
			{"torso": "mail", "lower": "trousers", "helmet": "montefortino", "shield": "oval", "weapons": ["spear", "sword"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "trousers", "helmet": "montefortino", "shield": "oval", "weapons": ["sword", "spear"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "mail", "lower": "trousers", "helmet": "none", "shield": "oval", "cape": Color(0.45, 0.1, 0.1), "weapons": ["sword"], "armor": Color(0.6, 0.55, 0.45)},
		],
	},
	"german_tribe": {
		"main": [Color(0.4, 0.33, 0.25), Color(0.3, 0.32, 0.22), Color(0.45, 0.4, 0.35)], "accent": [Color(0.3, 0.22, 0.15), Color(0.55, 0.45, 0.3)],
		"hose": [Color(0.35, 0.3, 0.22)], "boot": Color(0.25, 0.17, 0.1), "beard": 0.9,
		"hair": [Color(0.6, 0.45, 0.22), Color(0.4, 0.28, 0.14), Color(0.75, 0.62, 0.38)], "horse": [Color(0.35, 0.25, 0.15), Color(0.2, 0.15, 0.1)],
		"tiers": [
			{"torso": "fur", "lower": "trousers", "helmet": "none", "shield": "oval", "weapons": ["spear", "axe"]},
			{"torso": "mail", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["spear", "sword"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["sword", "spear"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "fur", "lower": "trousers", "helmet": "spangen", "shield": "round", "cape": Color(0.45, 0.42, 0.4), "weapons": ["sword", "axe"]},
		],
	},
	"saxon": {
		"main": [Color(0.4, 0.33, 0.25), Color(0.3, 0.35, 0.4)], "accent": [Color(0.5, 0.15, 0.1)],
		"hose": [Color(0.35, 0.3, 0.22)], "boot": Color(0.25, 0.17, 0.1), "beard": 0.9,
		"hair": [Color(0.6, 0.45, 0.22), Color(0.4, 0.28, 0.14)], "horse": [Color(0.35, 0.25, 0.15)],
		"tiers": [
			{"torso": "tunic", "lower": "trousers", "helmet": "none", "shield": "round", "weapons": ["spear", "axe"]},
			{"torso": "tunic", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["spear", "sword"]},
			{"torso": "mail", "lower": "trousers", "helmet": "spangen", "shield": "round", "weapons": ["axe", "sword"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "mail", "lower": "trousers", "helmet": "spangen", "shield": "round", "cape": Color(0.25, 0.3, 0.45), "weapons": ["sword"], "armor": Color(0.55, 0.5, 0.42)},
		],
	},
	"roman": {
		"main": [Color(0.62, 0.1, 0.08)], "accent": [Color(0.7, 0.55, 0.28)],
		"hose": [Color(0.62, 0.1, 0.08)], "boot": Color(0.35, 0.22, 0.12), "beard": 0.25, "sandals": true, "horse": [Color(0.3, 0.2, 0.12), Color(0.85, 0.82, 0.78)],
		"shield_color": Color(0.6, 0.1, 0.08),
		"tiers": [
			{"torso": "mail", "lower": "skirt", "helmet": "montefortino", "shield": "scutum", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "segmentata", "lower": "skirt", "helmet": "galea", "shield": "scutum", "weapons": ["sword"], "armor": Color(0.55, 0.55, 0.58)},
			{"torso": "mail", "lower": "skirt", "helmet": "galea_cross", "shield": "scutum", "weapons": ["sword"], "armor": Color(0.5, 0.5, 0.53)},
			{"torso": "plate", "lower": "skirt", "helmet": "galea", "shield": "none", "cape": Color(0.55, 0.06, 0.06), "weapons": ["sword"], "armor": Color(0.72, 0.58, 0.32)},
		],
	},
	"carthage": {
		"main": [Color(0.85, 0.8, 0.68), Color(0.45, 0.15, 0.3)], "accent": [Color(0.65, 0.5, 0.25), Color(0.4, 0.12, 0.28)],
		"hose": [Color(0.8, 0.75, 0.62)], "boot": Color(0.4, 0.28, 0.16), "beard": 0.8, "sandals": true, "skin": [Color(0.72, 0.54, 0.4), Color(0.6, 0.44, 0.32)],
		"horse": [Color(0.35, 0.22, 0.12), Color(0.2, 0.15, 0.1)],
		"tiers": [
			{"torso": "tunic", "lower": "skirt", "helmet": "none", "shield": "oval", "weapons": ["spear", "sword"]},
			{"torso": "linen", "lower": "skirt", "helmet": "montefortino", "shield": "round", "weapons": ["spear", "sword"]},
			{"torso": "mail", "lower": "skirt", "helmet": "montefortino", "shield": "round", "weapons": ["sword", "spear"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "plate", "lower": "skirt", "helmet": "montefortino", "shield": "round", "cape": Color(0.4, 0.1, 0.3), "weapons": ["sword"], "armor": Color(0.7, 0.56, 0.3)},
		],
	},
	# ------------------------------------------------------------ Orta Çağ Avrupası
	"norman": {
		"main": [Color(0.4, 0.35, 0.3), Color(0.25, 0.3, 0.4)], "accent": [Color(0.6, 0.12, 0.1), Color(0.75, 0.6, 0.3)],
		"hose": [Color(0.3, 0.27, 0.22)], "boot": Color(0.22, 0.14, 0.08), "beard": 0.3, "horse": [Color(0.3, 0.2, 0.12), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "tunic", "lower": "trousers", "helmet": "nasal", "shield": "kite", "weapons": ["spear", "sword"]},
			{"torso": "mail", "lower": "skirt", "helmet": "nasal", "shield": "kite", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "skirt", "helmet": "nasal", "shield": "kite", "weapons": ["spear", "mace"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "mail", "lower": "skirt", "helmet": "nasal", "shield": "kite", "cape": Color(0.6, 0.12, 0.1), "weapons": ["sword"], "armor": Color(0.55, 0.55, 0.57)},
		],
	},
	"crusader": {
		"main": [Color(0.88, 0.86, 0.8), Color(0.15, 0.15, 0.15), Color(0.6, 0.1, 0.08)], "accent": [Color(0.65, 0.08, 0.07), Color(0.9, 0.88, 0.8)],
		"hose": [Color(0.4, 0.4, 0.42)], "boot": Color(0.2, 0.13, 0.08), "beard": 0.7, "surcoat_cross": true, "horse": [Color(0.85, 0.82, 0.78), Color(0.3, 0.2, 0.12)],
		"tiers": [
			{"torso": "tunic", "lower": "trousers", "helmet": "kettle", "shield": "heater", "weapons": ["spear", "sword"]},
			{"torso": "mail", "lower": "skirt", "helmet": "nasal", "shield": "heater", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "mail", "lower": "skirt", "helmet": "great_helm", "shield": "heater", "weapons": ["sword", "mace"], "armor": Color(0.5, 0.5, 0.52)},
			{"torso": "mail", "lower": "skirt", "helmet": "great_helm", "shield": "heater", "cape": Color(0.88, 0.86, 0.8), "weapons": ["sword"], "armor": Color(0.55, 0.55, 0.57)},
		],
	},
	"fr_medieval": {
		"main": [Color(0.15, 0.2, 0.45), Color(0.85, 0.82, 0.75)], "accent": [Color(0.8, 0.68, 0.3), Color(0.6, 0.1, 0.08)],
		"hose": [Color(0.25, 0.25, 0.3)], "boot": Color(0.2, 0.13, 0.08), "beard": 0.5, "horse": [Color(0.3, 0.2, 0.12), Color(0.85, 0.82, 0.78)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "kettle", "shield": "heater", "weapons": ["spear", "halberd"]},
			{"torso": "mail", "lower": "skirt", "helmet": "kettle", "shield": "none", "weapons": ["sword", "halberd"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "plate", "lower": "trousers", "helmet": "bascinet", "shield": "heater", "weapons": ["sword", "mace", "zweihander"], "armor": Color(0.6, 0.6, 0.63)},
			{"torso": "plate", "lower": "trousers", "helmet": "great_helm", "shield": "heater", "cape": Color(0.12, 0.18, 0.5), "weapons": ["sword"], "armor": Color(0.65, 0.65, 0.68)},
		],
	},
	"en_medieval": {
		"main": [Color(0.6, 0.08, 0.08), Color(0.3, 0.38, 0.2), Color(0.85, 0.82, 0.75)], "accent": [Color(0.85, 0.7, 0.3), Color(0.15, 0.2, 0.4)],
		"hose": [Color(0.3, 0.28, 0.22)], "boot": Color(0.2, 0.13, 0.08), "beard": 0.6, "horse": [Color(0.3, 0.2, 0.12), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "kettle", "shield": "none", "weapons": ["halberd", "sword"]},
			{"torso": "buff", "lower": "trousers", "helmet": "hood", "shield": "none", "weapons": ["sword", "axe"]},
			{"torso": "plate", "lower": "trousers", "helmet": "bascinet", "shield": "heater", "weapons": ["sword", "zweihander", "mace"], "armor": Color(0.6, 0.6, 0.63)},
			{"torso": "plate", "lower": "trousers", "helmet": "great_helm", "shield": "heater", "cape": Color(0.6, 0.08, 0.08), "weapons": ["sword"], "armor": Color(0.65, 0.65, 0.68)},
		],
	},
	"de_medieval": {
		"main": [Color(0.9, 0.9, 0.88), Color(0.85, 0.75, 0.2), Color(0.12, 0.12, 0.12)], "accent": [Color(0.1, 0.1, 0.1), Color(0.85, 0.75, 0.2)],
		"hose": [Color(0.3, 0.3, 0.32)], "boot": Color(0.15, 0.1, 0.07), "beard": 0.7, "surcoat_cross": true, "cross_color": Color(0.08, 0.08, 0.08),
		"horse": [Color(0.85, 0.82, 0.78), Color(0.2, 0.15, 0.1)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "kettle", "shield": "heater", "weapons": ["spear", "halberd"]},
			{"torso": "mail", "lower": "skirt", "helmet": "kettle", "shield": "none", "weapons": ["sword", "halberd"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "plate", "lower": "trousers", "helmet": "great_helm", "shield": "heater", "weapons": ["sword", "zweihander"], "armor": Color(0.6, 0.6, 0.63)},
			{"torso": "plate", "lower": "trousers", "helmet": "great_helm", "shield": "heater", "cape": Color(0.92, 0.92, 0.9), "weapons": ["sword"], "armor": Color(0.62, 0.62, 0.65)},
		],
	},
	"polish": {
		"main": [Color(0.6, 0.1, 0.1), Color(0.85, 0.82, 0.78)], "accent": [Color(0.85, 0.82, 0.78), Color(0.75, 0.6, 0.3)],
		"hose": [Color(0.35, 0.3, 0.25)], "boot": Color(0.35, 0.15, 0.08), "beard": 0.6, "horse": [Color(0.35, 0.22, 0.12), Color(0.85, 0.82, 0.78)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "kettle", "shield": "none", "weapons": ["axe", "spear"]},
			{"torso": "mail", "lower": "skirt", "helmet": "kettle", "shield": "heater", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "plate", "lower": "trousers", "helmet": "bascinet", "shield": "heater", "weapons": ["sword", "mace"], "armor": Color(0.6, 0.6, 0.63)},
			{"torso": "plate", "lower": "trousers", "helmet": "bascinet", "shield": "heater", "cape": Color(0.6, 0.1, 0.1), "weapons": ["sword"], "armor": Color(0.65, 0.65, 0.68)},
		],
	},
	"it_medieval": {
		"main": [Color(0.85, 0.85, 0.82), Color(0.6, 0.1, 0.08), Color(0.2, 0.4, 0.25)], "accent": [Color(0.7, 0.08, 0.08), Color(0.8, 0.68, 0.3)],
		"hose": [Color(0.6, 0.1, 0.08), Color(0.85, 0.85, 0.82)], "boot": Color(0.2, 0.13, 0.08), "beard": 0.5, "surcoat_cross": true, "cross_color": Color(0.7, 0.08, 0.08),
		"horse": [Color(0.3, 0.2, 0.12), Color(0.85, 0.82, 0.78)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "kettle", "shield": "heater", "weapons": ["spear", "halberd"]},
			{"torso": "mail", "lower": "trousers", "helmet": "kettle", "shield": "none", "weapons": ["sword", "spear"], "armor": Color(0.45, 0.45, 0.47)},
			{"torso": "plate", "lower": "trousers", "helmet": "bascinet", "shield": "heater", "weapons": ["sword", "mace"], "armor": Color(0.6, 0.6, 0.63)},
			{"torso": "plate", "lower": "trousers", "helmet": "bascinet", "shield": "heater", "cape": Color(0.3, 0.1, 0.25), "weapons": ["sword"], "armor": Color(0.68, 0.62, 0.5)},
		],
	},
	# ------------------------------------------------------------ Yeni Çağ (barut)
	"tercio": {
		"main": [Color(0.55, 0.45, 0.3), Color(0.3, 0.25, 0.2)], "accent": [Color(0.65, 0.1, 0.08), Color(0.85, 0.75, 0.4)],
		"hose": [Color(0.3, 0.25, 0.2)], "boot": Color(0.25, 0.15, 0.08), "beard": 0.8, "sash": Color(0.7, 0.1, 0.08),
		"horse": [Color(0.3, 0.2, 0.12)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "weapons": ["sword", "pike"]},
			{"torso": "buff", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["pike", "sword"]},
			{"torso": "plate", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["pike", "zweihander"], "armor": Color(0.55, 0.55, 0.58)},
			{"torso": "plate", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "cape": Color(0.12, 0.1, 0.1), "weapons": ["sword"], "armor": Color(0.25, 0.25, 0.27)},
		],
	},
	"portuguese": {
		"main": [Color(0.3, 0.32, 0.4), Color(0.5, 0.42, 0.3)], "accent": [Color(0.85, 0.82, 0.75), Color(0.15, 0.3, 0.55)],
		"hose": [Color(0.3, 0.3, 0.32)], "boot": Color(0.25, 0.15, 0.08), "beard": 0.8, "horse": [Color(0.3, 0.2, 0.12)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["pike", "sword"]},
			{"torso": "buff", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["sword", "halberd"]},
			{"torso": "plate", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["sword", "pike"], "armor": Color(0.55, 0.55, 0.58)},
			{"torso": "plate", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "cape": Color(0.15, 0.3, 0.55), "weapons": ["sword"], "armor": Color(0.6, 0.6, 0.63)},
		],
	},
	"renaissance_fr": {
		"main": [Color(0.15, 0.2, 0.5), Color(0.85, 0.75, 0.3)], "accent": [Color(0.85, 0.75, 0.3), Color(0.9, 0.9, 0.88)],
		"hose": [Color(0.85, 0.75, 0.3), Color(0.15, 0.2, 0.5)], "boot": Color(0.2, 0.13, 0.08), "beard": 0.6, "slashed": true,
		"horse": [Color(0.3, 0.2, 0.12), Color(0.85, 0.82, 0.78)],
		"tiers": [
			{"torso": "tunic", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "weapons": ["pike", "halberd"]},
			{"torso": "buff", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["halberd", "sword"]},
			{"torso": "plate", "lower": "trousers", "helmet": "bascinet", "shield": "none", "weapons": ["zweihander", "sword"], "armor": Color(0.6, 0.6, 0.63)},
			{"torso": "plate", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "cape": Color(0.15, 0.2, 0.5), "weapons": ["sword"], "armor": Color(0.65, 0.65, 0.68)},
		],
	},
	"swedish": {
		"main": [Color(0.2, 0.3, 0.55), Color(0.55, 0.45, 0.3)], "accent": [Color(0.85, 0.75, 0.2), Color(0.2, 0.3, 0.55)],
		"hose": [Color(0.3, 0.28, 0.25)], "boot": Color(0.25, 0.15, 0.08), "beard": 0.7, "sash": Color(0.85, 0.75, 0.2),
		"horse": [Color(0.3, 0.2, 0.12)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "weapons": ["pike", "sword"]},
			{"torso": "coat", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "weapons": ["musket", "sword"]},
			{"torso": "plate", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["pike", "sword"], "armor": Color(0.4, 0.4, 0.42)},
			{"torso": "coat", "lower": "trousers", "helmet": "plumed_hat", "shield": "none", "cape": Color(0.2, 0.3, 0.55), "weapons": ["sword"]},
		],
	},
	"fr_modern": {
		"main": [Color(0.12, 0.18, 0.45)], "accent": [Color(0.75, 0.1, 0.08), Color(0.92, 0.92, 0.9)],
		"hose": [Color(0.92, 0.92, 0.9)], "boot": Color(0.1, 0.08, 0.07), "beard": 0.3, "crossbelt": true, "gaiters": true,
		"horse": [Color(0.3, 0.2, 0.12), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "coat", "lower": "trousers", "helmet": "shako", "shield": "none", "weapons": ["musket"]},
			{"torso": "coat", "lower": "trousers", "helmet": "bearskin", "shield": "none", "weapons": ["musket", "sword"]},
			{"torso": "plate", "lower": "trousers", "helmet": "dragoon", "shield": "none", "weapons": ["sword"], "armor": Color(0.7, 0.7, 0.72)},
			{"torso": "coat", "lower": "trousers", "helmet": "bicorne", "shield": "none", "weapons": ["sword"], "epaulettes": true},
		],
	},
	"en_modern": {
		"main": [Color(0.65, 0.08, 0.06)], "accent": [Color(0.15, 0.2, 0.45), Color(0.92, 0.92, 0.9)],
		"hose": [Color(0.9, 0.88, 0.82), Color(0.25, 0.27, 0.32)], "boot": Color(0.1, 0.08, 0.07), "beard": 0.2, "crossbelt": true, "gaiters": true,
		"horse": [Color(0.3, 0.2, 0.12), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "coat", "lower": "trousers", "helmet": "tricorne", "shield": "none", "weapons": ["musket"]},
			{"torso": "coat", "lower": "trousers", "helmet": "mitre", "shield": "none", "weapons": ["musket", "sword"]},
			{"torso": "coat", "lower": "trousers", "helmet": "dragoon", "shield": "none", "weapons": ["sword"]},
			{"torso": "coat", "lower": "trousers", "helmet": "bicorne", "shield": "none", "weapons": ["sword"], "epaulettes": true},
		],
	},
	"austrian": {
		"main": [Color(0.9, 0.88, 0.82)], "accent": [Color(0.6, 0.1, 0.1), Color(0.15, 0.3, 0.2)],
		"hose": [Color(0.9, 0.88, 0.82), Color(0.2, 0.3, 0.5)], "boot": Color(0.1, 0.08, 0.07), "beard": 0.3, "crossbelt": true, "gaiters": true,
		"horse": [Color(0.3, 0.2, 0.12), Color(0.15, 0.12, 0.1)],
		"tiers": [
			{"torso": "coat", "lower": "trousers", "helmet": "tricorne", "shield": "none", "weapons": ["musket"]},
			{"torso": "coat", "lower": "trousers", "helmet": "shako", "shield": "none", "weapons": ["musket", "sword"]},
			{"torso": "plate", "lower": "trousers", "helmet": "dragoon", "shield": "none", "weapons": ["sword"], "armor": Color(0.15, 0.15, 0.16)},
			{"torso": "coat", "lower": "trousers", "helmet": "bicorne", "shield": "none", "weapons": ["sword"], "epaulettes": true},
		],
	},
	"de_modern": {
		"main": [Color(0.1, 0.15, 0.35)], "accent": [Color(0.7, 0.1, 0.08), Color(0.85, 0.75, 0.3)],
		"hose": [Color(0.85, 0.8, 0.65)], "boot": Color(0.1, 0.08, 0.07), "beard": 0.2, "crossbelt": true, "gaiters": true,
		"horse": [Color(0.15, 0.12, 0.1), Color(0.3, 0.2, 0.12)],
		"tiers": [
			{"torso": "coat", "lower": "trousers", "helmet": "tricorne", "shield": "none", "weapons": ["musket"]},
			{"torso": "coat", "lower": "trousers", "helmet": "mitre", "shield": "none", "weapons": ["musket", "sword"]},
			{"torso": "plate", "lower": "trousers", "helmet": "tricorne", "shield": "none", "weapons": ["sword"], "armor": Color(0.7, 0.7, 0.72), "main_override": Color(0.9, 0.88, 0.82)},
			{"torso": "coat", "lower": "trousers", "helmet": "bicorne", "shield": "none", "weapons": ["sword"], "epaulettes": true},
		],
	},
	"it_modern": {
		"main": [Color(0.2, 0.35, 0.25), Color(0.15, 0.2, 0.4)], "accent": [Color(0.75, 0.7, 0.6), Color(0.75, 0.1, 0.08)],
		"hose": [Color(0.75, 0.7, 0.6), Color(0.25, 0.27, 0.32)], "boot": Color(0.12, 0.08, 0.06), "beard": 0.6, "crossbelt": true,
		"horse": [Color(0.3, 0.2, 0.12)],
		"tiers": [
			{"torso": "buff", "lower": "trousers", "helmet": "morion", "shield": "none", "weapons": ["musket", "sword"]},
			{"torso": "coat", "lower": "trousers", "helmet": "shako", "shield": "none", "weapons": ["musket"]},
			{"torso": "coat", "lower": "trousers", "helmet": "bersaglieri", "shield": "none", "weapons": ["musket"]},
			{"torso": "coat", "lower": "trousers", "helmet": "bicorne", "shield": "none", "weapons": ["sword"], "epaulettes": true},
		],
	},
}


static func has(outfit: String) -> bool:
	return outfit.contains(":") and KITS.has(outfit.split(":")[0])


## Kit + kademe birleşik görünüm sözlüğü.
static func style(outfit: String) -> Dictionary:
	var parts := outfit.split(":")
	var kit: Dictionary = KITS.get(parts[0], KITS["turk_ancient"])
	var tier := clampi(int(parts[1]) if parts.size() > 1 else 0, 0, 3)
	var out: Dictionary = kit.duplicate()
	out.erase("tiers")
	var t: Dictionary = kit.tiers[tier]
	for k in t.keys():
		out[k] = t[k]
	out["tier"] = tier
	out["kit"] = parts[0]
	return out

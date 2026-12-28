extends RefCounted
## The languages the game speaks. The words are written in Swedish in the
## code and looked up in i18n/strings.csv (tools/i18n_langs.py fills in the
## other columns). English unless another is chosen in the settings.

const Settings := preload("res://scripts/settings.gd")

const LANGS := [
	["en", "English"], ["sv", "Svenska"], ["de", "Deutsch"], ["fr", "Français"],
	["es", "Español"], ["pt_BR", "Português (Brasil)"], ["it", "Italiano"],
	["pl", "Polski"], ["ru", "Русский"], ["tr", "Türkçe"], ["ja", "日本語"],
	["ko", "한국어"], ["zh_CN", "简体中文"], ["zh_TW", "繁體中文"],
]

## IM Fell has Latin letters only: Cyrillic, kana, hangul and Chinese come
## from Noto Serif (fonts/, SIL OFL, cut down by tools/subset_fonts.py to the
## letters the game uses), the chosen language's first so that shared Han
## characters take the right shapes. Bundled, as the web has no fonts of its own.
const SYSTEM := {
	"ja": "res://fonts/NotoSerifJP-Skyholm.ttf",
	"ko": "res://fonts/NotoSerifKR-Skyholm.ttf",
	"zh_CN": "res://fonts/NotoSerifSC-Skyholm.ttf",
	"zh_TW": "res://fonts/NotoSerifTC-Skyholm.ttf",
}
const SERIF := "res://fonts/NotoSerif-Skyholm.ttf"
const FONTS := ["res://fonts/IMFeENrm28P.ttf", "res://fonts/IMFellEnglishSC.ttf", "res://fonts/IMFeENit28P.ttf"]


static func saved() -> String:
	return String(Settings.get_value("general", "language", "en"))


static func index(code: String) -> int:
	for i in LANGS.size():
		if LANGS[i][0] == code:
			return i
	return 0


static func use(code: String) -> void:
	TranslationServer.set_locale(code)
	# the chosen language's script first, then the rest, so the list of
	# languages in the settings shows every name in its own letters
	var order: Array = [code] if SYSTEM.has(code) else []
	order.append("serif")
	for k in SYSTEM:
		if k != code:
			order.append(k)
	var chain: Array[Font] = []
	for k in order:
		chain.append(load(SYSTEM.get(k, SERIF)))
	for path in FONTS:
		(load(path) as Font).fallbacks = chain

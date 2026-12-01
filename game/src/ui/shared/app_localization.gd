class_name AppLocalization
extends RefCounted
## The interface language. Source text and message keys stay English; a
## translation changes only what the interface shows. Saved settings, cities,
## tool IDs, and report IDs do not change.
##
## Pretendard (SIL OFL 1.1, https://github.com/orioncactus/pretendard) supplies
## the Hangul glyphs. It is a fallback of the interface fonts, so Latin text
## keeps its usual font.

const DEFAULT := "en"
# language code -> name in that language. Each code other than English has a
# translation in res://assets/localization
const LANGUAGES: Dictionary[String, String] = { "en": "English", "ko": "한국어", "ja": "日本語" }
const TRANSLATIONS: Dictionary[String, String] = { "ko": "res://assets/localization/ko.po", "ja": "res://assets/localization/ja.po" }
const REGULAR_FONT = preload("res://assets/fonts/pretendard/Pretendard-Regular.otf")
const BOLD_FONT = preload("res://assets/fonts/pretendard/Pretendard-Bold.otf")

# Use installed Japanese fonts without copying proprietary system fonts.
# Windows and macOS use their installed fonts; Linux can supply Noto Sans CJK JP.
static var _japanese_regular: SystemFont
static var _japanese_bold: SystemFont
static var _loaded := false


static func normalize(value: Variant) -> String:
	return str(value) if LANGUAGES.has(str(value)) else DEFAULT


# The language codes in the order of the Settings list.
static func codes() -> Array[String]:
	return LANGUAGES.keys()


static func select(value: String) -> void:
	if not _loaded:
		for code: String in TRANSLATIONS:
			TranslationServer.add_translation(load(TRANSLATIONS[code]) as Translation)

		_loaded = true

	TranslationServer.set_locale(normalize(value))


# Add Hangul and installed Japanese fallback fonts.
static func with_fallback(font: Font, bold := false) -> Font:
	if font == null:
		return null

	var fallback: Font = BOLD_FONT if bold else REGULAR_FONT

	if not fallback in font.fallbacks:
		font.fallbacks = font.fallbacks + [fallback]

	if _japanese_regular == null:
		_japanese_regular = SystemFont.new()
		_japanese_regular.font_names = PackedStringArray(["Yu Gothic", "Meiryo", "Hiragino Sans", "Hiragino Kaku Gothic ProN", "Noto Sans CJK JP", "Noto Sans JP"])
		_japanese_bold = SystemFont.new()
		_japanese_bold.font_names = _japanese_regular.font_names
		_japanese_bold.font_weight = 700

	var japanese: Font = _japanese_bold if bold else _japanese_regular

	if not japanese in font.fallbacks:
		font.fallbacks = font.fallbacks + [japanese]

	return font

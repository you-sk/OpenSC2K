extends SceneTree
## The interface language: translated text, Hangul glyphs, the setting, and
## translations whose format placeholders match their source text.

# a literal percent sign (%%) can move; the other placeholders fill in order
const FORMAT := "%[-+0-9.*]*[sdifxXc]"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var previous := TranslationServer.get_locale()
	_check_placeholders()

	AppLocalization.select("ko")
	assert(TranslationServer.get_locale() == "ko")
	assert(tr("Water Pipes") != "Water Pipes")
	assert(tr("Population: %s") % "12,345" == "인구: 12,345")
	assert(tr("Fire", "budget") != tr("Fire"), "Fire spending and the fire disaster have different translations")

	# The fallback fonts supply the Hangul glyphs of each interface font.
	var fonts: Array[Font] = [NewspaperFonts.headline(), NewspaperFonts.body(), NewspaperFonts.interface(),
		AppUiThemeDefinitions.build("light").default_font, AppUiThemeDefinitions.build("dark").default_font]

	for font in fonts:
		for character in "물펌프수도관전선도로한글시장":
			assert(_has_char(font, character.unicode_at(0)), "%s has no Hangul" % font)

	AppLocalization.select("ja")
	assert(TranslationServer.get_locale() == "ja")
	assert(tr("Water Pipes") == "水道管")
	assert(tr("Population: %s") % "12,345" == "人口: 12,345")
	assert(tr("Untranslated prototype string") == "Untranslated prototype string")
	assert(tr("Fire", "budget") != tr("Fire"), "Japanese distinguishes fire services from disasters")
	var budget_dialog := preload("res://src/ui/city_windows/budget_dialog.tscn").instantiate()
	var fire_label: Label = budget_dialog._label("Fire")
	assert(fire_label.text == tr("Fire", "budget"), "Budget labels use the spending context")
	fire_label.free()
	budget_dialog.free()
	var date := tr("{city} · {month} {year}").format({"city": "東京", "month": tr("January"), "year": 1900})
	assert(date.contains("東京") and date.contains("1900") and not date.contains("{"), "Named date fields survive translation")

	for font in fonts:
		for character in "日本語あいうえおカタカナ都市設定水道管":
			assert(_has_char(font, character.unicode_at(0)), "%s has no Japanese glyph" % font)

	# Translate before formatting, keeping a user-provided name intact.
	var save_dialog := SaveChangesDialog.new()
	root.add_child(save_dialog)
	var city_name := "港町 %s {city}"
	save_dialog.set_city(city_name)
	assert(save_dialog.dialog_text == tr("Save changes to %s before you continue?") % city_name)
	assert(save_dialog.dialog_text.contains(city_name))
	save_dialog.queue_free()

	# Each ordinance tooltip translates both pieces before joining them.
	var ordinance_control := OrdinanceWindowControl.new()
	root.add_child(ordinance_control)
	for index in ordinance_control.ordinance_checks.size():
		var effect: String = OrdinanceWindowControl.EFFECTS[index]
		assert(tr(effect) != effect, "Every ordinance effect has a Japanese translation")
		assert(ordinance_control.ordinance_checks[index].tooltip_text == tr(effect) + "\n" + tr("The adjacent amount shows the estimated annual budget effect."))
	ordinance_control.queue_free()

	var status_bar := preload("res://src/ui/shell/city_status_bar.tscn").instantiate() as CityStatusBar
	root.add_child(status_bar)
	status_bar.set_environment(Vector3i.ZERO, "Clear")
	assert(tr("Clear", "weather") != tr("Clear"), "Weather and the clear command use different contexts")
	assert(status_bar.weather_label.text == tr("Weather: %s") % tr("Clear", "weather"))
	status_bar.queue_free()

	# Scenario localization is display-only, and never guesses from a city name.
	var briefing := "A custom scenario with 42 goals."
	assert(JapaneseScenarioBriefings.translate(briefing) == briefing)
	assert(JapaneseScenarioBriefings.fingerprint("Extended Description: Alpha\r\n  Beta\tGamma") == "Alpha Beta Gamma".sha256_text())
	assert(JapaneseScenarioBriefings.SUMMARIES.size() == 36)
	var scenario_dialog := preload("res://src/ui/startup/scenario_intro_dialog.tscn").instantiate() as ScenarioIntroDialog
	root.add_child(scenario_dialog)
	scenario_dialog.set_briefing("Custom %s city", null, briefing)
	assert(scenario_dialog.title == tr("Scenario: %s") % "Custom %s city")
	assert(scenario_dialog.text_view.text == briefing)
	assert(scenario_dialog._requirement_text("at least 42") == tr("at least %s") % "42")
	assert(scenario_dialog._requirement_text("at most 5") == tr("at most %s") % "5")
	assert(scenario_dialog._goal_text("Power Plant tiles") == tr("%s tiles") % tr("Power Plant"))
	scenario_dialog.queue_free()

	# Data overlays translate complete hover strings, including exact-value mode.
	var map_doc := EmptyCityTemplate.create(16)
	var map_city := CityState.from_document(map_doc)
	for mode in CityViewMode.DATA_MODES:
		var title: String = CityDataView.TITLES[CityViewMode.DATA_MODES.find(mode)]
		assert(tr(title) != title, "Untranslated data-view title: " + title)
		var value_before := CityDataView.value(map_city, mode, 0, 0)
		var color_before := CityDataView.color(value_before, mode)
		var japanese := CityDataView.tile_text(map_city, mode, Vector2i.ZERO, true)
		AppLocalization.select("en")
		var english := CityDataView.tile_text(map_city, mode, Vector2i.ZERO, true)
		assert(japanese != english, "Hover text must translate: " + title)
		assert(japanese.get_slice("0x", 1) == english.get_slice("0x", 1), "Exact values must not change")
		assert(CityDataView.value(map_city, mode, 0, 0) == value_before)
		assert(CityDataView.color(value_before, mode) == color_before)
		AppLocalization.select("ja")
	assert(tr("Decline", "growth") != tr("Decline"), "Growth decline is not rejecting a proposal")

	# The setting keeps its value. An unknown language is English.
	var path := "user://localization-test-%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	assert(AppSettingsStore.load_values(path).ui_language == "en")
	var preferences := AppPreferences.new()
	preferences.ui_language = "ja"
	preferences.default_mayor_name = "日本の市長"
	assert(AppSettingsStore.save_values(0.5, 0.5, false, path, preferences.save_options()) == OK)
	var saved := AppSettingsStore.load_values(path)
	assert(saved.ui_language == "ja" and saved.default_mayor_name == "日本の市長")
	assert(AppLocalization.normalize("xx") == "en")

	var dialog := preload("res://src/ui/settings/app_settings_dialog.tscn").instantiate() as AppSettingsDialog
	root.add_child(dialog)
	assert(dialog.language_selector.item_count == AppLocalization.LANGUAGES.size())

	for index in AppLocalization.codes().size():
		dialog.language_selector.select(index)
		assert(dialog.selected_values().ui_language == AppLocalization.codes()[index])

	# The logo is not translated. A tool button changes with the language.
	var menu := (load("res://src/ui/startup/main_menu_control.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	var title := menu.get_node("Center/Panel/Content/GameTitle") as Control

	for label: Label in title.get_children():
		assert(not label.can_auto_translate(), "The logo letters keep their text")

	var palette := CityChildToolPalette.new()
	root.add_child(palette)
	# Every catalog group is reachable from the ordinary city toolbar.
	for group_index in ToolCatalog.GROUPS.size():
		var group := ToolCatalog.group(group_index)
		assert(tr(group.name) != group.name, "Japanese tool group is missing: " + group.name)
		palette.show_tool_group(group_index, null)
		for subtool_index in group.tools.size():
			var tool := ToolCatalog.tool(group_index, subtool_index)
			assert(tr(tool.name) != tool.name, "Japanese tool is missing: " + tool.name)
			if tool.cost == 0:
				assert(palette._tool_price(tool) == tr("Free"))
			if palette.buttons.has(subtool_index):
				assert(palette.buttons[subtool_index].text.begins_with(palette._tool_name(tool)))
	assert(tr("Fire", "dispatch") != tr("Fire"), "Dispatch is a fire crew, not a fire disaster")
	var terrain_dialog := preload("res://src/ui/startup/new_city_terrain_dialog.tscn").instantiate()
	var tooltip: String = terrain_dialog._feature_tooltip("river", "Canyon")
	assert(tooltip.contains(tr("Canyon")) and not tooltip.contains("Canyon"), "Translate terrain constraints before composition")
	terrain_dialog.free()
	var query_dialog := preload("res://src/ui/tools/city_query_dialog.tscn").instantiate() as CityQueryDialog
	root.add_child(query_dialog)
	query_dialog._populate_summary("Plant\nMax. Output : 200 MWatts", null)
	var query_row := query_dialog.summary_rows.get_child(0).get_child(0)
	assert(query_row.get_child(0).text == tr("Max. Output"), "Trim source label padding before translation")
	assert(query_row.get_child(1).text == tr("%s MWatts") % "200")
	assert(query_dialog._translated_value("$1,000/acre") == tr("$%s/acre") % "1,000")
	assert(query_dialog._translated_value("Custom 100 feet name") == "Custom 100 feet name")
	query_dialog.queue_free()
	palette.show_tool_group(CityToolIds.Group.WATER, null)
	var button := palette.buttons[CityToolIds.Water.PIPES] as Button
	assert(button.text.begins_with(tr("Water Pipes")))
	assert(button.tooltip_text.contains(tr("Cost: %s").get_slice("%s", 0)))

	AppLocalization.select("en")
	await process_frame
	assert(button.text.begins_with("Water Pipes"), "The tool buttons change with the language")
	assert(tr("Population: %s") % "12,345" == "Population: 12,345")
	assert(ToolCatalog.tool(CityToolIds.Group.WATER, CityToolIds.Water.PIPES).id == "pipes")

	TranslationServer.set_locale(previous)
	dialog.queue_free()
	palette.queue_free()
	menu.queue_free()
	DirAccess.remove_absolute(path)
	await process_frame
	print("PASS: interface language")
	quit()


# Each translation has the format placeholders of its source text, in order.
func _check_placeholders() -> void:
	var expression := RegEx.create_from_string(FORMAT)

	for code: String in AppLocalization.TRANSLATIONS:
		var translation := load(AppLocalization.TRANSLATIONS[code]) as Translation

		for message: StringName in translation.get_message_list():
			var source := String(message)
			var translated := String(translation.get_message(message))
			var expected := expression.search_all(source).map(func(found: RegExMatch) -> String: return found.get_string())
			var actual := expression.search_all(translated).map(func(found: RegExMatch) -> String: return found.get_string())
			assert(expected == actual, "%s: %s has other placeholders than %s" % [code, translated, source])


func _has_char(font: Font, character: int) -> bool:
	if font.has_char(character):
		return true

	for fallback: Font in font.fallbacks:
		if fallback.has_char(character):
			return true

	return false

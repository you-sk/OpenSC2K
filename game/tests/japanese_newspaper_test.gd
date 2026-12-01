extends SceneTree
## Synthetic grammar and generated cities: no original fixture is required.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var previous := TranslationServer.get_locale()
	var data := _grammar()
	var before := data.grammar.duplicate()
	var teams := PackedStringArray(["港町チーム"])
	AppLocalization.select("ja")
	for type in 67:
		var record := NewsQueue.StoryRecord.new(type, 0, PackedByteArray([255, 255, 255]))
		var original := NewspaperText.render_story(data, record, 471, "港町 %s", "山田", teams)
		assert(original.ok, original.error)
		var digest := JapaneseNewspaperText.render_story(data, record, 471, "港町 %s", "山田", teams)
		assert(digest.ok and not digest.headline.is_empty() and not digest.article.is_empty())
		assert(digest.headline != original.headline, "Every recognized story type has a digest")
		assert(digest.argument == original.argument and digest.auxiliary == original.auxiliary)
		assert(digest.random_state == original.random_state, "Localization must not spend RNG")
		assert(record.argument == 0 and record.auxiliary == PackedByteArray([255, 255, 255]))
		var headline := JapaneseNewspaperText.render_headline(data, record, 471, "港町 %s", "山田", teams)
		assert(headline.headline == digest.headline and headline.article.is_empty())
		var again := JapaneseNewspaperText.render_story(data, record, 471, "港町 %s", "山田", teams)
		assert(again.article == digest.article and again.random_state == digest.random_state)
	assert(data.grammar == before)
	var names := JapaneseNewspaperText.compose(2, 0, 1, "港町 %s {city}", "山田", teams)
	assert(names[1].contains("港町 %s {city}") and names[1].contains("山田"))
	assert(JapaneseNewspaperText.compose(9, 7, 1, "", "", teams)[1].contains("7%"))
	assert(JapaneseNewspaperText.compose(10, 3, 1, "", "", teams)[1].contains("3%"))
	assert(JapaneseNewspaperText.compose(3, 1, 1, "", "", teams)[1].contains("10000"))
	assert(JapaneseNewspaperText.compose(8, 0, 1, "", "", teams)[1].contains(teams[0]))
	for type in [0, 3, 4, 5, 7, 8, 9, 10, 41, 42]:
		for argument in [-1, 999]:
			assert(JapaneseNewspaperText.compose(type, argument, -1, "", "", teams).size() == 2)
	var record := NewsQueue.StoryRecord.new(2, 0, PackedByteArray([255, 255, 255]))
	var original := NewspaperText.render_story(data, record, 471, "Town", "Mayor", teams)
	for code in ["en", "ko"]:
		AppLocalization.select(code)
		assert(JapaneseNewspaperText.localize(original, record, 471, "Town", "Mayor", teams) == original)
	AppLocalization.select("ja")
	var failed := NewspaperText.Result.new()
	failed.error = "bad grammar"
	assert(JapaneseNewspaperText.localize(failed, record, 471, "", "", teams) == failed)
	var unknown := NewsQueue.StoryRecord.new(999, 0, PackedByteArray([255, 255, 255]))
	assert(JapaneseNewspaperText.localize(original, unknown, 471, "", "", teams) == original)
	_check_page(data)
	TranslationServer.set_locale(previous)
	print("PASS: Japanese newspaper types, arguments, names, deterministic state, language fallback and page layout")
	quit()


func _grammar() -> DataUsaResource:
	var data := DataUsaResource.new()
	data.bases.resize(DataUsaResource.TABLE_ENTRY_COUNT)
	data.counts.resize(DataUsaResource.TABLE_ENTRY_COUNT)
	data.counts.fill(1)
	data.offsets.resize(DataUsaResource.PHRASE_COUNT)
	data.offsets.fill(1)
	data.grammar = PackedByteArray([0])
	data.grammar.append_array("city =+mayor ~ reports $".to_ascii_buffer())
	data.grammar.append(0)
	return data


func _check_page(data: DataUsaResource) -> void:
	var document := EmptyCityTemplate.create()
	var city := CityState.from_document(document)
	var misc := document.find_chunk("MISC").decoded_payload.duplicate()
	assert(NewsQueue.initialize_session(misc, SimRandom.new(123)).ok)
	assert(NewsQueue.insert(misc, 2, 0).ok)
	assert(document.find_chunk("MISC").set_decoded_payload(misc))
	var english_document := Sc2File.new()
	assert(english_document.parse(document.serialize().data))
	var english_city := CityState.from_document(english_document)
	var dialog := NewspaperDialog.new()
	root.add_child(dialog)
	AppLocalization.select("en")
	dialog.open_reports(english_city, english_document, data, {}, 123, 0)
	var expected_misc := english_document.find_chunk("MISC").decoded_payload.duplicate()
	dialog.hide()
	AppLocalization.select("ja")
	dialog.open_reports(city, document, data, {}, 123, 0)
	assert(document.find_chunk("MISC").decoded_payload == expected_misc, "Japanese display must preserve native saved substitutions")
	assert(dialog.page.headlines[0].contains(city.display_name()))
	assert(not dialog.page.articles[0].is_empty() and not dialog.page.weather_article.is_empty())
	assert(not dialog.page.opinion_article.is_empty())
	for index in 6:
		dialog.paper_view.size = Vector2(1088, 680)
		dialog.paper_view.show_content(dialog.page, index)
		assert(dialog.paper_view.diagnostics.fits, "Japanese paper content overflows")
	var story := dialog.paper_view.articles[0]
	dialog.reader.open(story.read_title, story.read_text)
	assert(dialog.reader.text_label.text == NewspaperReader.pre_line(story.read_text))
	dialog.free()

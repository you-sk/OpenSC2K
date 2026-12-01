class_name JapaneseNewspaperText
extends RefCounted
## Japanese event digests, not translations of the original random prose.
## Render the original grammar first so saved substitutions and RNG stay exact.

const WEATHER := ["寒い", "晴れ", "暑い", "霧", "肌寒い", "曇り", "雪", "雨", "強風", "吹雪", "ハリケーン", "竜巻"]
const NEEDS := [
	["発電所が必要", "発電所の整備が求められています。発電能力と送電線の接続を確認しましょう。"],
	["道路・鉄道の整備を求める声", "市民が交通網の充実を求めています。住宅地区と職場を結ぶ経路を確認しましょう。"],
	["警察体制の充実を求める声", "市民が警察の対応を求めています。警察署の配置、電力、予算を確認しましょう。"],
	["消防体制の充実を求める声", "消防サービスへの要望が出ています。消防署の対応範囲と予算を確認しましょう。"],
	["水不足の報告", "水の供給が不足しているとの報告です。ポンプ場の電力と水道管の接続、給水範囲を確認しましょう。"],
	["病院の整備を求める声", "市民が医療サービスの充実を求めています。病院の数と予算を確認しましょう。"],
	["学校の整備を求める声", "市民が教育環境の改善を求めています。学校の数と予算を確認しましょう。"],
	["工業地区が海港を要望", "産業の発展に向け、海港の整備が求められています。海岸の用地と交通接続を確認しましょう。"],
	["商業地区が空港を要望", "商業の発展に向け、空港の整備が求められています。用地、電力、交通接続を確認しましょう。"],
	["住民が動物園を要望", "住民が動物園を求めています。費用と用地を確認し、娯楽施設の整備を検討しましょう。"],
	["住民がスタジアムを要望", "住民がスタジアムを求めています。費用と用地を確認し、スポーツ施設の整備を検討しましょう。"],
	["住民がマリーナを要望", "住民がマリーナを求めています。水辺の用地と予算を確認しましょう。"],
	["住民が公園を要望", "住民が公園を求めています。身近な緑地や憩いの場所の整備を検討しましょう。"],
	["工業地区に都市間接続が必要", "工業地区から都市間接続への要望が出ています。マップの境界につながる交通網を確認しましょう。"],
	["商業地区に都市間接続が必要", "商業地区から都市間接続への要望が出ています。マップの境界につながる交通網を確認しましょう。"],
]
const DISASTERS := ["火災", "洪水", "航空機事故", "ヘリコプター事故", "竜巻", "地震", "怪獣の襲来", "原子炉の炉心溶融", "マイクロ波災害", "火山噴火", "汚染災害", "化学物質の流出", "ハリケーン", "暴動"]
const SUBJECTS := ["交通渋滞", "汚染", "犯罪", "失業", "税負担", "教育", "健康"]
const MILESTONES := [2000, 10000, 30000, 60000, 90000, 120000, 500000, 1000000, 5000000, 10000000]
const INVENTIONS := ["ガス発電", "原子力発電", "太陽光発電", "風力発電", "マイクロ波発電", "核融合発電", "空港"]
const INNOVATIONS := ["高速道路", "バス交通", "地下鉄", "浄水施設", "海水淡水化施設", "アルコロジー", "アルコロジー", "アルコロジー", "アルコロジー", "新技術"]
# General/filler stories have no reliable event details in the saved record.
# Summarize their topic instead of inventing casualties, scores, or quotations.
const REPORTS := {
	6: ["海外の戦争に関する報道", "海外の戦争や紛争を扱う記事です。市内の災害発生を知らせる記事ではありません。"],
	11: ["政治の動向", "政治の動きを伝える一般記事です。市の税率や条例を確認するには予算画面を開いてください。"],
	12: ["外交の動向", "外交や国際情勢を扱う一般記事です。この記事だけでは市内の施設被害を意味しません。"],
	13: ["災害に関する一般報道", "災害を話題にした一般記事です。市内で発生した災害については、災害の通知とマップを確認してください。"],
	14: ["医療の話題", "医療に関する一般記事です。都市の医療体制は病院の配置と予算画面で確認できます。"],
	15: ["明るい話題", "暮らしの明るい話題を扱う一般記事です。都市の人口や財政の状況は、各種レポートで確認できます。"],
	16: ["犯罪の多さが課題に", "犯罪の多さが報告されています。犯罪マップ、警察署の対応範囲、予算を確認しましょう。"],
	17: ["交通渋滞が課題に", "交通量の多さが報告されています。混雑する道路や、職場までの交通経路を確認しましょう。"],
	18: ["汚染の高さが課題に", "汚染の高さが報告されています。汚染マップで発生源を確認し、配置や条例を見直しましょう。"],
	19: ["教育水準の改善を求める声", "教育水準の低さが報告されています。学校や大学の整備状況と予算を確認しましょう。"],
	20: ["健康状態の改善を求める声", "市民の健康状態に課題が報告されています。病院と保健関連の予算・条例を確認しましょう。"],
	21: ["雇用の確保が課題に", "雇用情勢の厳しさが報告されています。商業・工業の需要と、住民が職場に通える交通網を確認しましょう。"],
	36: ["発電所の老朽化に注意", "耐用年数に近づいた発電所についての報告です。施設を調査し、更新の資金と代わりの電力を準備しましょう。"],
	37: ["刑務所の過密が課題に", "刑務所の収容状況について警告が出ています。施設の統計と犯罪対策を確認しましょう。"],
	38: ["教育施設についての報告", "教育施設の状況について報告が出ています。学校・大学の統計と教育予算を確認しましょう。"],
	39: ["橋の崩落を報告", "橋の崩落が報告されています。交通網の切断箇所を確認し、復旧と維持費の確保を検討しましょう。"],
	40: ["森林の撤去に抗議", "森林の撤去に対する抗議が報告されています。開発と緑地の保全の両立を検討しましょう。"],
	61: ["犯罪が少ないとの報告", "犯罪が少ない状態が報告されています。警察サービスと地域の安全を維持しましょう。"],
	62: ["交通の流れは良好", "交通量の指標が良好との報告です。人口増加に備え、交通網のつながりを維持しましょう。"],
	63: ["汚染は低い水準", "汚染が低い水準にあるとの報告です。今後の開発でも環境への影響に配慮しましょう。"],
	64: ["教育水準は良好", "教育水準が良好との報告です。人口構成に合わせて教育施設と予算を維持しましょう。"],
	65: ["健康状態は良好", "市民の健康状態が良好との報告です。医療サービスを維持しましょう。"],
	66: ["雇用情勢は良好", "雇用情勢が良好との報告です。住宅と職場を結ぶ交通網を維持しましょう。"],
}
const LOCAL_GUIDES := [
	["まちづくり案内：電力と水", "地区の成長には電力や水などの基盤が必要です。発電所、送電線、水道管がつながっているか確認しましょう。"],
	["まちづくり案内：交通網", "道路や鉄道は住宅と職場を結びます。線路や駅の途切れを調べ、都市マップで混雑を確認しましょう。"],
	["まちづくり案内：予算", "建設費に加えて、公共サービスの運営費にも備えましょう。予算画面では税率と年末の資金予測を確認できます。"],
	["まちづくり案内：公共サービス", "警察・消防・教育・医療は施設と予算に支えられています。調査ツールで個々の施設の状況を確認できます。"],
	["まちづくり案内：需要", "住宅・商業・工業の需要指標は開発の手掛かりになります。地区を指定した後も交通や電力などの整備が必要です。"],
]


static func render_story(data: DataUsaResource, record: NewsQueue.StoryRecord, seed: int,
		city: String, mayor: String, teams: PackedStringArray) -> NewspaperText.Result:
	return localize(NewspaperText.render_story(data, record, seed, city, mayor, teams), record, seed, city, mayor, teams)


static func render_headline(data: DataUsaResource, record: NewsQueue.StoryRecord, seed: int,
		city: String, mayor: String, teams: PackedStringArray) -> NewspaperText.Result:
	return localize(NewspaperText.render_headline(data, record, seed, city, mayor, teams), record, seed, city, mayor, teams, true)


static func localize(original: NewspaperText.Result, record: NewsQueue.StoryRecord, seed: int,
		city: String, mayor: String, teams: PackedStringArray, headline_only := false) -> NewspaperText.Result:
	if TranslationServer.get_locale().get_slice("_", 0) != "ja" or not original.ok or record == null:
		return original
	var digest := compose(record.type, record.argument, seed, city, mayor, teams)
	if digest.is_empty():
		return original
	var result := NewspaperText.Result.new()
	result.ok = original.ok
	result.error = original.error
	result.argument = original.argument
	result.auxiliary = original.auxiliary.duplicate()
	result.random_state = original.random_state
	result.headline = digest[0]
	result.article = "" if headline_only else digest[1]
	return result


static func compose(type: int, argument: int, seed: int, city: String, mayor: String,
		teams: PackedStringArray) -> PackedStringArray:
	if type >= 46 and type <= 60:
		return PackedStringArray(NEEDS[type - 46])
	if type >= 22 and type <= 35:
		var disaster: String = DISASTERS[type - 22]
		return PackedStringArray([disaster + "の被害を報告", "%sから%sについての報告です。被害を受けた道路や施設、電力・水道の接続を確認し、復旧を進めましょう。" % [city, disaster]])
	if type >= 42 and type <= 45:
		var subject := _item(SUBJECTS, argument, "都市の暮らし")
		return PackedStringArray([subject + "に市民の関心", "%sでは%sについて市民の関心が集まっています。市長はグラフや都市マップ、予算画面で状況を確認し、必要な対策を検討しましょう。" % [city, subject]])
	if REPORTS.has(type):
		return PackedStringArray(REPORTS[type])
	match type:
		0:
			var weather := _item(WEATHER, argument, "不明")
			return PackedStringArray(["天気：" + weather, "%sの天気は「%s」です。天候の変化は水の供給や一部の発電所の能力に影響します。災害の警報にも注意しましょう。" % [city, weather]])
		1:
			return PackedStringArray(LOCAL_GUIDES[posmod(seed, LOCAL_GUIDES.size())])
		2:
			return PackedStringArray([city + "、新たな出発", "%sのまちづくりが始まりました。市長%sのもと、住宅・商業・工業地区と道路、電力、水道などの整備が課題になります。予算を確認しながら都市を育てていきましょう。" % [city, mayor]])
		3:
			var milestone := "新たな成長の節目" if argument < 0 or argument >= MILESTONES.size() else "人口%d人の節目" % MILESTONES[argument]
			return PackedStringArray([city + "、" + milestone, "%sが%sを超えました。都市の成長に合わせて、公共サービスと交通網、資金計画を見直しましょう。" % [city, milestone]])
		4, 5:
			var invention := _item(INVENTIONS if type == 4 else INNOVATIONS, argument, "新技術")
			return PackedStringArray([invention + "の登場", "%sの登場が報じられています。利用できる施設は建設メニューで確認できます。導入費用と維持費を見比べ、都市の計画に役立てましょう。" % invention])
		7:
			var economy := _item(["低迷", "弱含み", "堅調", "好調"], argument, "変化")
			return PackedStringArray(["全国経済：" + economy, "全国経済の動向について「%s」との報告です。景気の動きと都市の需要を確認し、開発や予算の計画に生かしましょう。" % economy])
		8:
			var team := teams[argument] if argument >= 0 and argument < teams.size() and not teams[argument].is_empty() else "地元チーム"
			return PackedStringArray([team + "のスポーツ便り", "%sに関するスポーツ記事です。試合の細かな結果はこの日本語要約では省略しています。スタジアムの利用状況は施設の調査で確認できます。" % team])
		9, 10:
			var direction := "引き上げ" if type == 9 else "引き下げ"
			var rate := "%d%%" % argument if argument >= 0 and argument <= 100 else "新しい水準"
			return PackedStringArray(["基準金利を" + direction, "基準金利が%sられ、%sになったとの報告です。債券を新たに発行する前に、予算画面で適用利率と返済負担を確認しましょう。" % [direction, rate]])
		41:
			var ordinance := "条例" if argument < 0 or argument >= OrdinanceCommand.NAMES.size() else str(TranslationServer.translate(OrdinanceCommand.NAMES[argument]))
			return PackedStringArray([ordinance + "についての報道", "%sで「%s」について報じられています。現在の施行状態、効果、年間費用は条例画面で確認してください。" % [city, ordinance]])
	return PackedStringArray()


static func _item(values: Array, index: int, fallback: String) -> String:
	return str(values[index]) if index >= 0 and index < values.size() else fallback

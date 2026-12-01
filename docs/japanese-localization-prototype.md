# Japanese localization prototype

This branch starts at v0.4.0. It adds Japanese to Settings and translates 552
interface messages. Untranslated messages keep their English source text.
Coverage includes startup/settings, construction tools and facility descriptions,
city layers and weather/status messages, save/load prompts and file selection,
budget controls, all 20 ordinance names and effects, advisor messages,
construction errors, and terrain choices. Original-game newspaper and library content is
outside this prototype. Many other interface messages still use English.

The font fallback uses installed Yu Gothic, Meiryo, Noto Sans CJK JP, or
Noto Sans JP. Japanese glyph availability must be checked on each platform.
No proprietary font or original SimCity data is included.

## Validation

Verified on Windows with the existing Godot 4.7 editor and the v0.4.0
release DLLs, referenced locally without copying them:

- Headless editor import and project startup, with Dummy audio.
- `godot --headless --audio-driver Dummy --path game --script res://tests/localization_test.gd`
  passed: English/Korean behavior, Japanese text and glyph coverage,
  format placeholders, setting serialization, language selector, and tool UI.
- Live main menu and General settings: Japanese rendered without clipping.
- English/Japanese selection and persistence across process restart.
- A new 32 x 32 city started through the remote API in an isolated profile.

The Windows validation runner now normalizes test paths, closes temporary logs
before reopening them, and uses directory junctions and hardlinks when Windows
does not permit symlinks. Its Python regression suite passes all 26 tests.
The `GODOT` environment variable selects the existing editor.

For local GDScript work with the existing release DLLs:

```powershell
python tools/validate_project.py --test localization_test --test new_city_dialog_options_test --test settings_viewport_height_test --reuse-native --skip-native-tests
```

This run passes parsing, startup, the three selected tests, fixture hash checking,
and diff checking (7 PASS). Native compilation is explicitly recorded as SKIP.
`--reuse-native` requires `--skip-native-tests` and is rejected for strict or
release validation. It checks that the libraries exist, not source freshness.
Rust was not changed, built, or tested.

The separate `budget_dialog_test` was attempted but skipped because
`references/SIMCITY2000` is not available. Live budget display was checked with
the user's imported DOS packs: Japanese date order, fire-services context,
controls and labels fit at 1280 x 800. A localization regression also checks the
budget label context. These checks do not replace the full budget test.
The full headless suite has not passed and is still required before merge.

The local `game/override.cfg` selects an isolated prototype profile and is not
committed. Normal player settings and saves are not used for validation.
This is a source prototype, not a packaged release or a complete translation.

AI-assisted using Codex for implementation and validation. A human review is
required before proposing the change to the upstream project.

## Gameplay translation follow-up

The city interface, save/load interface, and budget details were implemented in
that order, with separate commits. The final focused run used:

```powershell
python tools/validate_project.py --test localization_test --test ordinance_identity_test --test file_dialog_history_test_write --test file_dialog_history_test_read --reuse-native --skip-native-tests
```

Result: 8 PASS, 0 FAIL, 1 SKIP (native compilation explicitly reused).
The localization regression covers user-supplied city names in the save prompt,
the two translated pieces of each ordinance tooltip, and separate contexts for
the clear command and clear weather. File history write/read and ordinance IDs
also pass. Save formats, simulation rules, and native code did not change.

Live checks at 1280 x 800 with Dummy audio and the isolated prototype profile:

- City layers, weather and the power-plant-needed message render in Japanese.
- The file picker title, path, favorites, recent locations, filename, format,
  and save/cancel controls render in Japanese.
- The exit confirmation preserves the city name and shows all three choices.
- All 20 ordinance names, budget totals, bonds and an advisor message fit.

Original-game newspaper/library content and other untranslated UI remain outside
this increment. Native error details can still be English. Full headless/release
validation and the original CapeQuest budget fixture test remain outstanding.
No new game, engine, font, or original-asset downloads were needed. Temporary
editing helpers were removed; small ignored validation logs remain locally.

# Japanese localization prototype

This branch starts at v0.4.0. It adds Japanese to Settings and translates 52
interface messages. Untranslated messages keep their English source text.
Original-game newspaper and library content is outside this prototype.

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

The standard `tools/validate_project.py --test localization_test` command
was attempted but fails before running tests on Windows: registry() compares
Windows backslash paths with slash-separated test IDs. The full headless suite
has not passed and is still required before merge. Rust was not changed or built.

The local `game/override.cfg` selects an isolated prototype profile and is not
committed. Normal player settings and saves are not used for validation.
This is a source prototype, not a packaged release or a complete translation.

AI-assisted using Codex for implementation and validation. A human review is
required before proposing the change to the upstream project.

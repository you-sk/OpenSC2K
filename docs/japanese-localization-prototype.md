# Japanese localization prototype

This branch starts at v0.4.0. It adds Japanese to Settings and translates 1543
interface messages. Untranslated messages keep their English source text.
Coverage includes startup/settings, construction tools and facility descriptions,
city layers and weather/status messages, save/load prompts and file selection,
budget controls, all 20 ordinance names and effects, advisor messages,
construction errors, terrain choices, and Japanese newspaper event digests.
Original library content and some other interface messages still use English.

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
The full original-game suite has not passed. In this fork it is optional; see the public validation policy below.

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

At that increment, original-game newspaper/library content and other untranslated
UI remained outside the work. Newspaper support is added below. Native error details can still be English. Full headless/release
validation and the original CapeQuest budget fixture test remain outstanding.
No new game, engine, font, or original-asset downloads were needed. Temporary
editing helpers were removed; small ignored validation logs remain locally.

## Japanese newspaper digests

Korean original newspapers use imported Johab grammar data. Japanese uses the
existing imported grammar first, then replaces only the displayed headline and
article with an event digest. It needs no Japanese original game or new native
binary. The original argument, auxiliary choices, and random state are retained.
English and Korean still use the original text path. Unknown types and native
rendering errors retain their original behavior.

All 67 standard story types have Japanese presentation. Digests cover founding,
population milestones, technology, rates, weather, sports topics, disasters,
services requested by citizens, ordinances, and opinion subjects. General news
is reduced to its topic; random local filler becomes deterministic city-building
guidance. Sports scores, original jokes, quotations, and detailed disaster damage
are not translated or invented. This is a gameplay-oriented digest, not a full
translation of the original stories. Switching the UI language to English shows
the original prose again. Japanese city and mayor names are preserved in the
digests even when the English grammar cannot encode them.

Paper names, dates, prices, section headings and article continuation links are
localized. The language-setting tooltip explains Japanese newspaper summaries.

Validation with Dummy audio and reused release DLLs:

```powershell
python tools/validate_project.py --test japanese_newspaper_test --test johab_newspaper_test --test localization_test --reuse-native --skip-native-tests
```

Result: 7 PASS, 0 FAIL, 1 SKIP (native compilation). The new test uses a synthetic
grammar and a generated city, so it does not need the missing original test-city
fixtures. It covers all types, bounds, names, financial values, repeatability,
headline/article consistency, unchanged source grammar and story records, RNG,
English/Korean fallback, native failures, all six paper layouts, and the reader.
The generated city's newspaper MISC bytes match after opening in English and
Japanese. The existing Johab import/render regression also passes.

Live Windows checks with the user's existing GOG DOS packs confirmed a Japanese
founding paper, city/mayor names, weather, opinion, prices and date at 1280 x 800.
Clicking the founding story opened its full Japanese digest without clipping.
The test city was discarded; normal player saves and original packs were not
changed. No original assets or fonts are included in the repository.

## Visible gameplay UI sweep

All catalog tool and group names now have Japanese translations, including the
bulldozer terrain controls. Free tool prices and fire-service dispatch use their
appropriate translations. New-city terrain descriptions and constraints are
translated before composition. Population/industry labels, graph series, and
common query labels and units are covered; query numbers and custom names remain
unchanged.

Live Dummy-audio checks confirmed that bulldozer choices, population, industry,
and new-city controls fit their windows. A query-window check identified the
remaining unit strings, now covered by a regression test alongside padded native
report labels and custom-name preservation.

The final selected validation run (`localization_test` and
`new_city_dialog_options_test`, with `--reuse-native --skip-native-tests`) passed
6 checks with no failures and 1 explicit native-build skip. This is not a full
suite or release certification. Specialized tool descriptions and original
library content may still contain English.

Existing executable libraries and original packs were reused. No large download
or duplicated game data was introduced by this sweep.
## Scenario briefings and remaining interface

Japanese gameplay summaries cover the 18 imported DOS scenarios, including the
objectives and time limits. The 36 opening/selection descriptions are recognized
by SHA-256 fingerprints after whitespace normalization. No original scenario
text or assets are stored in the repository. Unknown or modified descriptions
fall back to their original text; English/Korean are unchanged. The scenario
files, simulation objectives, city names and signs are not rewritten.

Scenario headings, progress tables, completion/failure messages, construction
and undo notifications, settings help, control bindings, export dialogs, disaster
names and the SCURK editing interface gained translations. Generated text now
translates before interpolation where needed. Library reports, legal credits,
mod-provided text, advanced diagnostics and some native error details can still
be English; this does not claim complete localization.

A read-only local check loaded all 18 scenarios and checked all 36 descriptions,
English fallback, and unchanged original-file hashes. The existing scenario
scene case also passed (normalization, missing images, scrolling and closing).
The Atlanta introduction and goal table were checked visually with Dummy audio.
Selected localization and settings-height validation passed 6 checks with no
failures and 1 native-build skip, reusing the existing v0.4.0 libraries.
Full headless/release validation remains outstanding as noted above.

The desktop Japanese-prototype shortcut now passes only `--path` for the game;
its `--audio-driver Dummy` argument was removed for normal play. Automated tests
and live validation continue to use Dummy audio. Music and effects volumes were
already 0.8. Actual speaker output was not tested by automation.

No downloads or large data copies were required. Only source translations and
small validation logs are retained; disposable validation settings are removed.
## Data-view localization

The View menu and all eleven data-view names now have Japanese entries. The
isometric legend explicitly translates its custom-drawn headings, gradient ends,
growth midpoint and utility states, using the interface font with Japanese
fallbacks. Hover descriptions translate before formatting, including terrain and
water levels, land values and Shift-held exact values. The status message uses
the same data-view title. Growth decline has its own context, separate from
rejecting a military proposal.

A regression checks every data-view hover description in Japanese and English,
with identical numeric values, colors and hexadecimal details. Selected local
validation passes parsing, startup, localization, fixture hashes and diff checks
(5 PASS, 1 native-build SKIP). Live Dummy-audio checks covered the View menu,
Crime with hover text, water supply, population growth, and height/water-depth
legends. This does not certify every unrelated game screen as fully translated.
## Fork validation policy

Private original-game assets are not a prerequisite for integrating changes in
this fork. Use `python tools/validate_project.py --suite headless --public-only
--strict` (on one command line) for the public integration gate. This selects
132 registered checks and explicitly excludes 87 checks whose declared inputs
are original files or imported original-game packs. Selection is independent of
whether those private inputs happen to exist on the machine. Exclusions appear
in console output and `summary.json` under `excluded_tests`, never as passes.
Public dependency failures, runtime skips, and actual failures remain errors in
strict mode. An explicitly requested private test cannot be silently excluded.
`--public-only --suite release` is rejected: it is not full compatibility
certification. Use the public renderer suite for applicable rendering changes.

The reusable Actions workflow always runs public headless and native unit tests.
Its private compatibility job runs upstream, or in a fork that explicitly sets
the repository variable `ENABLE_PRIVATE_ASSET_TESTS=true` and provides the
`TEST_ASSETS_SSH_KEY` secret with access to the pinned asset repository. It never
runs for a cross-repository pull request. This gate also applies when the Release
workflow calls it. Private-job failures are not ignored when it is enabled.
The job summary states that public success does not certify original-game
compatibility and lists all excluded checks. No Actions permissions or secrets
were changed by this patch.

Local validation of the runner covers scope selection, missing public tools,
explicit-test rejection, exclusion reporting and existing runner behavior.
Workflow YAML and its embedded summary script were parsed locally. The entire
132-check public suite and hosted Actions have not been executed for this patch;
that requires the native build toolchain. No main-branch merge is included.
Runner regression tests: 29 passed. Existing release automation: all 23 passed
when test classes ran in separate processes. A combined run on this Windows
host exposed an existing `patch.dict(os.environ)` interaction: an empty injected
Git config value was lost, so later Git fixture initialization failed. The test
classes pass in isolation; the CI runner is macOS. This was not hidden as a pass
for the combined local invocation.
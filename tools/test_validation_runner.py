#!/usr/bin/env python3
"""Check selection, prerequisite failures, isolation, and false-positive protection."""
import contextlib
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading
import unittest
from unittest.mock import Mock, patch

import run_godot_check as godot_check
import validate_project as runner


class ValidationRunnerTest(unittest.TestCase):
    def setUp(self):
        # main() builds and tests the native crates. These checks cover only the runner
        for name in ('build', 'test'):
            patcher = patch.object(runner.build_native, name, return_value=[])
            patcher.start()
            self.addCleanup(patcher.stop)

    def test_public_scope_excludes_only_declared_private_inputs(self):
        entries = [dict(id='generated', requires=[]), dict(id='tool', requires=['ffmpeg']),
                   dict(id='new-public-fixture', requires=['fixtures/example.dat']),
                   dict(id='original', requires=['references/SIMCITY2000']),
                   dict(id='pack', requires=['ext/data/pack.json'])]
        public, excluded = runner.split_public_tests(entries)
        self.assertEqual([e['id'] for e in public], ['generated', 'tool', 'new-public-fixture'])
        self.assertEqual([e['id'] for e in excluded], ['original', 'pack'])
        self.assertIn('ext/data/pack.json', excluded[1]['reason'])
        selected = runner.select(runner.registry(), ['headless'], [])
        public, excluded = runner.split_public_tests(selected)
        self.assertIn('localization_test', [e['id'] for e in public])
        self.assertTrue(excluded)
        self.assertEqual(len(public) + len(excluded), len(selected))

    def test_public_scope_rejects_explicit_private_test_and_release_claim(self):
        entries = [dict(id='private', domain='ui', lane='product', requires=['ext/data/pack.json'])]
        for extra in (['--test', 'private'], ['--suite', 'release']):
            with patch.object(runner, 'registry', return_value=entries), \
                    patch.object(sys, 'argv', ['validate', '--public-only', '--list', *extra]), \
                    contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as error:
                runner.main()
            self.assertEqual(error.exception.code, 2)

    def test_public_strict_reports_exclusions_but_still_fails_missing_public_dependency(self):
        entries = [dict(id='private', domain='ui', lane='product', requires=['ext/data/pack.json']),
                   dict(id='public', domain='ui', lane='product', requires=['ffmpeg'])]
        with tempfile.TemporaryDirectory() as folder:
            output = Path(folder) / 'report'
            with patch.object(sys, 'argv', ['validate', '--public-only', '--strict', '--output', str(output)]), \
                    patch.object(runner, 'registry', return_value=entries), \
                    patch.object(runner, 'Project'), \
                    patch.object(runner, 'verify_city_fixtures'), \
                    patch.object(runner, 'missing_requirements', return_value=['ffmpeg']) as missing, \
                    patch.object(runner, 'execute', return_value=('PASS', 0, '')), \
                    contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(runner.main(), 1)
            self.assertEqual([call.args[0]['id'] for call in missing.call_args_list], ['public'])
            data = json.loads((output / 'summary.json').read_text())
            self.assertTrue(data['public_only'])
            self.assertEqual(data['selected_tests'], ['public'])
            self.assertEqual(data['excluded_tests'][0]['id'], 'private')
            self.assertNotIn('private', [e['id'] for e in data['results']])
            self.assertEqual(next(e['status'] for e in data['results'] if e['id'] == 'public'), 'FAIL')

    def test_fresh_projects_share_the_import_cache(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder) / 'checkout'
            (root / 'game').mkdir(parents=True)
            projects = []
            try:
                with patch.object(runner, 'ROOT', root):
                    for name in ('parse', 'worker'):
                        (Path(folder) / name).mkdir()
                        projects.append(runner.Project(Path(folder) / name))
                cache_file = projects[0].path / '.godot/imported-marker'
                cache_file.write_text('imported')
                self.assertEqual((projects[1].path / '.godot/imported-marker').read_text(), 'imported')
                self.assertEqual((root / 'game/.godot/imported-marker').read_text(), 'imported')
            finally:
                for project in projects:
                    project.close()

    def test_registry_matches_platform_paths_and_rejects_missing_registration(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / 'tools').mkdir()
            (root / 'game/tests/suites/scenes').mkdir(parents=True)
            (root / 'game/tests/example.gd').touch()
            (root / 'tools/validation_tests.json').write_text(json.dumps([
                dict(id='example', script='tests/example.gd', lane='product')]))
            with patch.object(runner, 'ROOT', root):
                self.assertEqual(runner.registry()[0]['id'], 'example')
                (root / 'game/tests/unregistered.gd').touch()
                with self.assertRaisesRegex(ValueError, 'tests/unregistered.gd'):
                    runner.registry()

    def test_link_cleanup_preserves_source(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            source = root / 'source'
            source.mkdir()
            (source / 'keep').write_text('original')
            destination = root / 'disposable'
            destination.mkdir()
            runner.link_input(source, destination / 'shared')
            self.assertEqual((destination / 'shared/keep').read_text(), 'original')
            runner.shutil.rmtree(destination)
            self.assertEqual((source / 'keep').read_text(), 'original')

    def test_prebuilt_native_requires_all_libraries(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            with patch.object(runner, 'ROOT', root):
                with self.assertRaisesRegex(OSError, 'Missing prebuilt'):
                    runner.verify_prebuilt_native()
                host = runner.build_native.host_folder()
                for module in runner.build_native.MODULES:
                    path = root / 'game/bin' / f'opensc2k_{module}' / host / runner.build_native.library_name(module)
                    path.parent.mkdir(parents=True)
                    path.write_bytes(b'test-library')
                # FluidSynth is also required, not just the game DLLs.
                with self.assertRaisesRegex(OSError, 'fluidsynth'):
                    runner.verify_prebuilt_native()

    def test_reuse_native_cannot_claim_release_validation(self):
        for extra in ([], ['--strict', '--skip-native-tests'], ['--suite', 'release', '--skip-native-tests']):
            with patch.object(sys, 'argv', ['validate', '--reuse-native', *extra]), \
                    contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as error:
                runner.main()
            self.assertEqual(error.exception.code, 2)

    def test_parallel_bound_and_failure_drain(self):
        entered = threading.Barrier(2)
        release = threading.Event()
        active = set()
        lock = threading.Lock()
        completed = []

        def execute(entry):
            with lock:
                active.add(entry)
            entered.wait(timeout=5)
            if entry == 'slow':
                assert release.wait(timeout=5)
            with lock:
                active.remove(entry)
            return entry != 'fail'

        def finish(entry, result):
            completed.append(entry)
            if entry == 'fail':
                release.set()
            return result

        self.assertFalse(runner.run_parallel(['fail', 'slow', 'must-not-start'],
                                             2, execute, finish, False))
        self.assertCountEqual(completed, ['fail', 'slow'])
        self.assertFalse(active)
        completed.clear()
        self.assertTrue(runner.run_parallel(['fail', 'next'], 1,
                                            lambda entry: entry != 'fail', finish, True))
        self.assertEqual(completed, ['fail', 'next'])

    def test_groups_preserve_native_and_persistence_order_without_losing_checks(self):
        entries = runner.select(runner.registry(), ['release'], [])
        groups = runner.execution_groups(entries)
        self.assertCountEqual([entry['id'] for group in groups for entry in group],
                              [entry['id'] for entry in entries])
        native = [entry['id'] for entry in entries if entry['lane'] == 'native']
        native_groups = [group for group in groups if any(e['lane'] == 'native' for e in group)]
        self.assertEqual([[e['id'] for e in group] for group in native_groups], [native])
        history = [group for group in groups if group[0].get('state') == 'file-history']
        self.assertEqual([[e['args'] for e in group] for group in history], [[['write'], ['read']]])
        serial = runner.execution_groups(entries, parallel=False)
        self.assertCountEqual([e['id'] for group in serial for e in group], [e['id'] for e in entries])
        self.assertEqual([[e['id'] for e in group] for group in serial if group[0]['lane'] == 'native'], [native])

    def test_scene_batch_rejects_incomplete_and_shutdown_failures(self):
        entries = [dict(id='a'), dict(id='b')]
        first = ('SCENE_CASE_START {"id":"a","pid":1}\nPASS: a\n'
                 'SCENE_CASE_END {"id":"a","code":0,"seconds":1}\n')
        cases = [('', ['FAIL', 'FAIL']),
                 (first, ['FAIL', 'FAIL']),
                 (first.replace('PASS: a', 'ERROR: engine') + 'SCENE_CASE_START {"id":"b","pid":1}\n'
                  'SCENE_CASE_END {"id":"b","code":0,"seconds":1}\n', ['FAIL', 'PASS']),
                 (first + 'SCENE_CASE_START {"id":"b","pid":1}\nSCRIPT ERROR: broken\n', ['PASS', 'FAIL']),
                 (first + 'SCENE_CASE_START {"id":"b","pid":1}\n'
                  'SCENE_CASE_END {"id":"b","code":0,"seconds":1}\nERROR: shutdown\n', ['PASS', 'FAIL'])]
        for content, expected in cases:
            with self.subTest(content=content):
                result = runner.scene_batch_results(entries, ('FAIL', 3, content))
                self.assertEqual([r[1][0] for r in result], expected)
                self.assertEqual([r[0] for r in result], ['a', 'b'])
        incomplete = runner.scene_batch_results(entries, ('PASS', 1, first))
        self.assertEqual([r[1][0] for r in incomplete], ['PASS', 'FAIL'])
        with self.assertRaises(ValueError):
            runner.scene_batch_results(entries, ('PASS', 1, 'SCENE_CASE_START {"id":"b"}\n'))

    def test_scene_cases_share_process_and_clean_up(self):
        first = ('assert(root.get_children().filter(func(child): return not ProjectSettings.has_setting("autoload/" + child.name)).size() == 1)\n'
                 '\troot.add_child(Node.new())\n'
                 '\troot.content_scale_factor = 1.5\n'
                 '\tget_tree().auto_accept_quit = false\n'
                 '\tAppUiTheme.select("dark", false)\n'
                 '\tOS.set_environment("OPENSC2K_GRAPHICS_PACK", "changed")\n'
                 '\tvar file = FileAccess.open("user://leftover.cfg", FileAccess.WRITE)\n'
                 '\tfile.store_string("leftover")\n\tfile.close()\n'
                 '\tDirAccess.make_dir_recursive_absolute("user://shader_cache")\n'
                 '\tfile = FileAccess.open("user://shader_cache/keep", FileAccess.WRITE)\n'
                 '\tfile.store_string("cache")\n\tfile.close()\n'
                 '\tquit()')
        second = ('assert(root.get_children().filter(func(child): return not ProjectSettings.has_setting("autoload/" + child.name)).size() == 1)\n'
                  '\tassert(root.content_scale_factor == 1.0)\n'
                  '\tassert(get_tree().auto_accept_quit)\n'
                  '\tassert(AppUiTheme.selected == "light" and AppUiTheme.translucent_menus)\n'
                  '\tassert(OS.get_environment("OPENSC2K_GRAPHICS_PACK") != "changed")\n'
                  '\tassert(not FileAccess.file_exists("user://leftover.cfg"))\n'
                  '\tassert(FileAccess.get_file_as_string("user://shader_cache/keep") == "cache")\n'
                  '\tawait process_frame\n\tquit()')
        result = self.run_scene_fixtures([first, second])
        self.assertEqual([r[1][0] for r in result], ['PASS', 'PASS'], result)
        pids = [json.loads(r[1][2].splitlines()[0].removeprefix('SCENE_CASE_START '))['pid'] for r in result]
        self.assertEqual(pids[0], pids[1])

    def test_scene_case_failure_skip_and_timeout(self):
        cases = [(['quit(2)', 'quit()'], True, ['FAIL', 'PASS']),
                 (['quit(2)', 'quit()'], False, ['FAIL', 'FAIL']),
                 (['print("SKIP: fixture")\n\tquit()', 'quit()'], True, ['SKIP', 'PASS']),
                 (['assert(false, "fixture failure")', 'quit()'], True, ['FAIL', 'FAIL']),
                 (['await get_tree().create_timer(30).timeout\n\tquit()', 'quit()'], True, ['FAIL', 'FAIL'])]
        for bodies, keep_going, expected in cases:
            with self.subTest(bodies=bodies, keep_going=keep_going):
                result = self.run_scene_fixtures(bodies, keep_going)
                self.assertEqual([r[1][0] for r in result], expected, result)

    def run_scene_fixtures(self, bodies, keep_going=True):
        with tempfile.TemporaryDirectory() as folder:
            project = runner.Project(folder)
            try:
                entries = []
                for index, body in enumerate(bodies):
                    name = f'case_{index}'
                    (project.path / (name + '.gd')).write_text(
                        'extends "res://tests/support/scene_test_case.gd"\n'
                        'func _initialize():\n\tcall_deferred("_run")\n'
                        'func _run():\n\t' + body + '\n')
                    entries.append(dict(id=name, script=name + '.gd', lane='product', timeout=2))
                with contextlib.redirect_stdout(io.StringIO()):
                    return runner.run_scene_batch(entries, project, os.environ.get('GODOT', 'godot'), None, keep_going)
            finally:
                project.close()

    def test_progress_watchdog_resets_for_each_case_and_stops_blocked_process(self):
        with tempfile.TemporaryDirectory() as folder:
            progress = Path(folder) / 'progress.json'
            code = ('import json, pathlib, sys, time\n'
                    'path = pathlib.Path(sys.argv[1])\n'
                    'for name in ("a", "b", "c"):\n'
                    ' path.write_text(json.dumps(dict(id=name, timeout=1)))\n'
                    ' time.sleep(0.6)\n')
            with contextlib.redirect_stdout(io.StringIO()):
                passed = runner.execute([sys.executable, '-c', code, str(progress)], timeout=1, progress=progress)
                progress.unlink()
                failed = runner.execute([sys.executable, '-c', code + 'time.sleep(30)', str(progress)],
                                        timeout=1, progress=progress)
            self.assertEqual(passed[0], 'PASS')
            self.assertEqual(failed[0], 'FAIL')
            self.assertLess(failed[1], 5)

    def test_registry_covers_every_script(self):
        entries = runner.registry()
        self.assertEqual(len({e['id'] for e in entries}), len(entries))

    def test_domains_keep_core_cases_and_history_dependency(self):
        entries = runner.registry()
        selected = runner.select(entries, ['formats', 'ui'], [])
        core = next(e for e in selected if e['id'] == 'test_runner')
        self.assertEqual(core['args'], ['{references}', 'formats', 'ui'])
        history = runner.select(entries, [], ['file_dialog_history_test_read'])
        self.assertEqual([e['args'] for e in history], [['write'], ['read']])
        with self.assertRaises(ValueError):
            runner.select(entries, [], ['missing-test'])

    def test_headless_selects_full_workflow_once(self):
        selected = runner.select(runner.registry(), ['headless'], [])
        ids = [e['id'] for e in selected]
        self.assertNotIn('runtime_ui_smoke', ids)
        self.assertEqual(ids.count('runtime_ui_integration'), 1)

    def test_headless_excludes_native_only_checks(self):
        entries = runner.registry()
        selected = runner.select(entries, ['headless'], [])
        self.assertTrue(all(e['lane'] in ('product', 'integration') for e in selected))
        native = runner.select(entries, ['renderer'], [])
        self.assertTrue(native)
        self.assertTrue(all(e['lane'] == 'native' for e in native))
        self.assertIn('city_gpu_geometry_test', {e['id'] for e in selected})

    def test_missing_and_unregistered_files_fail(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / 'tools').mkdir()
            (root / 'game/tests').mkdir(parents=True)
            manifest = root / 'tools/validation_tests.json'
            manifest.write_text(json.dumps([dict(id='gone', script='tests/gone.gd')]))
            with patch.object(runner, 'ROOT', root):
                with self.assertRaises(ValueError):
                    runner.registry()
                manifest.write_text('[]')
                (root / 'game/tests/new.gd').touch()
                with self.assertRaises(ValueError):
                    runner.registry()

    def test_script_error_and_timeout_cannot_pass(self):
        wrapper = runner.ROOT / 'tools/run_godot_check.py'
        for code, timeout in [("print('SCRIPT ERROR: fixture'); print('PASS');", '10'),
                              ('import time; time.sleep(10)', '0.1')]:
            result = subprocess.run([sys.executable, str(wrapper), sys.executable, '-c', code],
                                    env=dict(os.environ, GODOT_TEST_TIMEOUT_SECONDS=timeout),
                                    capture_output=True, timeout=10)
            self.assertNotEqual(result.returncode, 0)

    def test_interleaved_engine_error_cannot_pass(self):
        code = ("import sys; print('Leaked instance: RefCounted - Reference ', end='', flush=True); "
                "print('ERROR: 45 resources still in use at exit.', file=sys.stderr)")
        with contextlib.redirect_stdout(io.StringIO()):
            status, _, content = runner.execute([sys.executable, '-c', code])
        self.assertEqual(status, 'FAIL')
        self.assertIn('Reference ERROR:', content)
        with contextlib.redirect_stdout(io.StringIO()):
            status, _, content = runner.execute([sys.executable, '-c', "print('PASS: no errors')"])
        self.assertEqual(status, 'PASS')
        self.assertEqual(content, 'PASS: no errors\n')

    def test_split_error_is_detected_during_read_and_exit_drain(self):
        marker = b'ERROR:'
        for exited in (False, True):
            for split in range(1, len(marker)):
                with self.subTest(exited=exited, split=split):
                    prefix = b'Leaked instance: RefCounted - Reference ' + marker[:split]
                    suffix = marker[split:] + b' resources still in use at exit.\n'
                    process = Mock()
                    pending = True

                    def spawn(*args, stdout, **kwargs):
                        stdout.write(prefix)
                        stdout.flush()

                        def poll():
                            nonlocal pending
                            if pending:
                                pending = False
                                stdout.write(suffix)
                                stdout.flush()
                                return 0 if exited else None
                            return 0

                        process.poll.side_effect = poll
                        return process

                    with io.TextIOWrapper(io.BytesIO(), write_through=True) as console, \
                            contextlib.redirect_stdout(console), \
                            patch.object(sys, 'argv', ['run', 'fixture']), \
                            patch.object(godot_check.subprocess, 'Popen', side_effect=spawn), \
                            patch.object(godot_check.time, 'sleep'):
                        self.assertEqual(godot_check.main(), 1)
                        self.assertEqual(console.buffer.getvalue(), prefix + suffix)
                    self.assertEqual(process.terminate.call_count, 0 if exited else 1)

    def test_skip_is_reported_separately(self):
        with contextlib.redirect_stdout(io.StringIO()) as console:
            status, _, _ = runner.execute([sys.executable, '-c', "print('SKIP: missing fixture')"],
                                          name='skip')
            self.assertEqual(status, 'SKIP')
        self.assertIn('[skip] SKIP: missing fixture', console.getvalue())
        with patch.object(runner.shutil, 'which', return_value=None):
            self.assertEqual(runner.missing_requirements({'requires': ['ffmpeg']}), ['ffmpeg'])

    def test_console_streams_before_exit_and_can_also_save_logs(self):
        with tempfile.TemporaryDirectory() as folder:
            marker = Path(folder) / 'received'
            log = Path(folder) / 'check.log'
            code = ('import pathlib, sys, time\n'
                    'print("ready", flush=True)\n'
                    'deadline = time.monotonic() + 3\n'
                    'marker = pathlib.Path(sys.argv[1])\n'
                    'while not marker.exists() and time.monotonic() < deadline: time.sleep(0.01)\n'
                    'assert marker.exists(), "Output was not streamed before exit"\n'
                    'print("done", file=sys.stderr)\n')
            report = runner.report

            def receive(message):
                report(message)
                if message == '[stream] ready':
                    marker.touch()

            with contextlib.redirect_stdout(io.StringIO()) as console, \
                    patch.object(runner, 'report', side_effect=receive):
                status, _, content = runner.execute([sys.executable, '-c', code, str(marker)],
                                                     log, name='stream')
            self.assertEqual(status, 'PASS')
            self.assertEqual(content, 'ready\ndone\n')
            self.assertEqual(log.read_text(), content)
            self.assertEqual(console.getvalue(), '[stream] ready\n[stream] done\n')

    def test_default_run_does_not_create_log_directory(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            with patch.object(sys, 'argv', ['validate']), \
                    patch.object(runner, 'ROOT', root), \
                    patch.object(runner, 'registry', return_value=[]), \
                    patch.object(runner, 'verify_city_fixtures'), \
                    patch.object(runner, 'Project'), \
                    patch.object(runner, 'execute', return_value=('PASS', 0, '')) as execute, \
                    contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(runner.main(), 0)
            self.assertEqual(len(execute.call_args_list), 3)
            self.assertTrue(all(call.args[1] is None for call in execute.call_args_list))
            self.assertEqual(list(root.iterdir()), [])

    def test_release_rejects_missing_prerequisite(self):
        entry = next(e for e in runner.registry() if e['id'] == 'recorded_soundtrack_test')
        with tempfile.TemporaryDirectory() as folder:
            output = Path(folder) / 'results'
            with patch.object(sys, 'argv', ['validate', '--suite', 'release', '--output', str(output)]), \
                    patch.object(runner, 'select', return_value=[entry]), \
                    patch.object(runner, 'missing_requirements', return_value=['ffmpeg']), \
                    patch.object(runner, 'execute', return_value=('PASS', 0, '')), \
                    contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(runner.main(), 1)
            results = json.loads((output / 'summary.json').read_text())['results']
            self.assertEqual(next(r['status'] for r in results if r['id'] == entry['id']), 'FAIL')

    def test_strict_rejects_missing_tools_and_runtime_skips(self):
        entry = next(e for e in runner.registry() if e['id'] == 'recorded_soundtrack_test')
        for missing in ([], ['ffmpeg']):
            with self.subTest(missing=missing), \
                    patch.object(sys, 'argv', ['validate', '--strict']), \
                    patch.object(runner, 'select', return_value=[entry]), \
                    patch.object(runner, 'missing_requirements', return_value=missing), \
                    patch.object(runner, 'execute', return_value=('SKIP', 0, '')), \
                    contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(runner.main(), 1)

    def test_committed_city_fixture_hashes(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            target = root / 'game/tests/fixtures/cities'
            target.mkdir(parents=True)
            with patch.object(runner, 'ROOT', root):
                with self.assertRaisesRegex(ValueError, 'Missing committed'):
                    runner.verify_city_fixtures()
                for edge in (128, 256, 384, 512):
                    extension = 'SC2' if edge == 128 else 'sc2x'
                    path = target / f'generated-{edge}.{extension}'
                    path.write_bytes(str(edge).encode())
                    path.with_name(path.name + '.json').write_text(json.dumps(
                        {'output_sha256': runner.digest(path)}))
                runner.verify_city_fixtures()
                path.write_bytes(b'edited')
                with self.assertRaisesRegex(ValueError, 'hash mismatch'):
                    runner.verify_city_fixtures()
                self.assertEqual(path.read_bytes(), b'edited')

    def test_isolated_user_data_matches_godot(self):
        # Give concurrent engine processes separate settings and project files.
        user_paths = []
        def probe(marker):
            with tempfile.TemporaryDirectory() as folder:
                project = runner.Project(folder)
                try:
                    project.configure('probe')
                    (project.path / 'probe.gd').write_text(
                        'extends SceneTree\nfunc _init():\n'
                        '\tvar file = FileAccess.open("user://same-name.cfg", FileAccess.WRITE)\n'
                        f'\tfile.store_string("{marker}")\n\tfile.close()\n'
                        '\tprint("USER_PATH=", OS.get_user_data_dir())\n'
                        '\tprint("MARKER=", FileAccess.get_file_as_string("user://same-name.cfg"))\n'
                        '\tprint("FRAME_SLEEP=", OS.low_processor_usage_mode_sleep_usec)\n\tquit()\n')
                    output = subprocess.check_output([os.environ.get('GODOT', 'godot'), '--headless', '--audio-driver', 'Dummy',
                                                      '--path', str(project.path), '--script', 'res://probe.gd'], text=True)
                    return project.user, output
                finally:
                    project.close()

        def check(marker, result):
            user, output = result
            self.assertIn('USER_PATH=' + (user / 'probe').as_posix(), output)
            self.assertIn('MARKER=' + marker, output)
            self.assertIn('FRAME_SLEEP=1000', output, 'Headless tests use a short frame sleep')
            self.assertFalse(user.exists())
            user_paths.append(user)
            return True

        self.assertTrue(runner.run_parallel(['first', 'second'], 2, probe, check, False))
        self.assertEqual(len(set(user_paths)), 2)


if __name__ == '__main__':
    unittest.main()

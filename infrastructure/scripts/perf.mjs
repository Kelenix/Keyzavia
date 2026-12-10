#!/usr/bin/env node
// Reproducible performance measures (INTAKE §24, H17) on the connected Android phone or emulator:
// npm run perf (ANDROID_SERIAL picks the device when several are connected). Needs the local
// stack (npm run up), mobile/env/dev.json (npm run env), Flutter and the Android SDK.
// The app's data on that device is erased by the journeys it runs, and its release build is left
// installed: use a test device.
// Prints a Markdown table for docs/performance.md; details in mobile/build/perf/.
import { spawnSync } from 'node:child_process';
import { mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const MOBILE = join(ROOT, 'mobile');
const OUT = join(MOBILE, 'build', 'perf');
const SDK = process.env.ANDROID_HOME ?? process.env.ANDROID_SDK_ROOT ?? join(process.env.LOCALAPPDATA ?? '', 'Android', 'Sdk');
const ADB = join(SDK, 'platform-tools', process.platform === 'win32' ? 'adb.exe' : 'adb');
const APP = 'com.keyzavia.app.dev';
const APP_IME = `${APP}/com.keyzavia.keyboard.KeyzaviaInputMethodService`;
const DART_DEFINES = '--dart-define-from-file=env/dev.json';

function run(command, args, cwd = ROOT) {
  const windowsScript = process.platform === 'win32' && !command.endsWith('.exe');
  const result = spawnSync(command, args, { cwd, encoding: 'utf8', shell: windowsScript, maxBuffer: 64 << 20 });
  if (result.status !== 0) throw new Error(`${command} ${args.join(' ')} failed:\n${result.stdout}\n${result.stderr}`);
  return result.stdout;
}
const adb = (...args) => run(ADB, args);
const shell = (command) => adb('shell', command).trim();
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));
const median = (values) => values.toSorted((a, b) => a - b)[Math.floor(values.length / 2)];
const step = (text) => console.error(`… ${text}`);

/** Proportional set size of a process, in MB (dumpsys meminfo). */
function memory(processName) {
  const text = shell(`dumpsys meminfo ${processName}`);
  const kb = Number(/TOTAL PSS:\s+(\d+)/.exec(text)?.[1] ?? /^\s*TOTAL\s+(\d+)/m.exec(text)?.[1]);
  return Number.isFinite(kb) ? Math.round(kb / 1024) : null;
}

/** Centre of the first text field on screen, read from the accessibility tree. */
function textField() {
  const xml = adb('exec-out', 'uiautomator dump /sdcard/perf-ui.xml >/dev/null; cat /sdcard/perf-ui.xml');
  const node = /class="android\.widget\.EditText"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"/.exec(xml);
  if (!node) throw new Error('No text field on screen');
  const [x1, y1, x2, y2] = node.slice(1).map(Number);
  return [Math.round((x1 + x2) / 2), Math.round((y1 + y2) / 2)];
}

// One device for adb, flutter and gradle alike.
process.env.ANDROID_SERIAL ??= adb('devices').split(/\r?\n/).map((line) => line.split('\t'))
  .find(([, state]) => state?.trim() === 'device')?.[0];
if (!process.env.ANDROID_SERIAL) throw new Error('No Android device connected');

const report = { date: new Date().toISOString().slice(0, 10) };
mkdirSync(OUT, { recursive: true });

step('device');
report.device = {
  model: shell('getprop ro.product.model'),
  android: shell('getprop ro.build.version.release'),
  cores: Number(shell('nproc')),
  ramMb: Math.round(Number(/MemTotal:\s+(\d+)/.exec(shell('cat /proc/meminfo'))[1]) / 1024),
  screen: shell('wm size').split(':').pop().trim(),
};

step('app journeys and scrolling, profile mode (flutter drive)');
run('flutter', ['drive', '--profile', '--flavor', 'dev', DART_DEFINES, '--no-dds', '--driver=test_driver/perf_driver.dart',
  '--target=integration_test/app_test.dart', '-d', process.env.ANDROID_SERIAL], MOBILE);
report.frames = JSON.parse(readFileSync(join(OUT, 'scrolling.json'), 'utf8'));

step('release build: size for 64-bit ARM phones, then installed on the device');
run('flutter', ['build', 'apk', '--release', '--split-per-abi', '--flavor', 'dev', DART_DEFINES], MOBILE);
const apkFor = (abi) => join(MOBILE, 'build', 'app', 'outputs', 'flutter-apk', `app-${abi}-dev-release.apk`);
report.apkArm64Mb = Math.round(statSync(apkFor('arm64-v8a')).size / 1e5) / 10;
// flutter drive uninstalls its own build; the release one is what users get.
adb('install', '-r', apkFor(shell('getprop ro.product.cpu.abi')));

step('cold start of the app, 5 times (am start -W)');
const starts = [];
for (let i = 0; i < 5; i++) {
  shell(`am force-stop ${APP}`);
  await sleep(2000);
  starts.push(Number(/TotalTime:\s+(\d+)/.exec(shell(`am start -W -n ${APP}/com.keyzavia.app.MainActivity`))[1]));
}
report.coldStartMs = { median: median(starts), all: starts };

step('memory: app on its first screen, then the keyboard open in a new contact form (nothing saved)');
await sleep(15000);
report.appMemoryMb = memory(APP);
const previousIme = shell('settings get secure default_input_method');
shell(`ime enable ${APP_IME}`);
shell(`ime set ${APP_IME}`);
shell('am start -a android.intent.action.INSERT -t vnd.android.cursor.dir/contact');
await sleep(3000);
const [x, y] = textField();
shell(`input tap ${x} ${y}`);
await sleep(5000);
report.keyboardMemoryMb = memory(`${APP}:keyboard`);
shell('input keyevent KEYCODE_BACK'); // Closes the keyboard,
shell('input keyevent KEYCODE_BACK'); // then the empty form.
if (previousIme && previousIme !== 'null') shell(`ime set ${previousIme}`);

step('keyboard: key presses and opening (instrumented tests)');
adb('logcat', '-c');
run(join(MOBILE, 'android', process.platform === 'win32' ? 'gradlew.bat' : 'gradlew'), [
  ':keyboard:connectedDebugAndroidTest',
  '-Pandroid.testInstrumentationRunnerArguments.class=com.keyzavia.keyboard.KeyboardPerformanceTest,com.keyzavia.keyboard.KeyboardTypingTest#opensAsFastAsTheSystemKeyboard',
], join(MOBILE, 'android'));
const log = adb('logcat', '-d', '-s', 'KeyboardPerformance', 'KeyboardTypingTest');
const percentiles = (name) => Object.fromEntries(
  [...(new RegExp(`${name} (.*)`).exec(log)?.[1] ?? '').matchAll(/(\w+)=([\d.]+)/g)].map(([, k, v]) => [k, Number(v)]),
);
const opening = /Median opening \(ms\): Keyzavia (\d+), \S+ (\d+|null)/.exec(log);
report.keyboard = {
  pressMs: percentiles('press_ms'),
  suggestionsMs: percentiles('suggestions_ms'),
  drawMs: percentiles('draw_ms'),
  dictionaryLoadMs: Number(/dictionary_load_ms=(\d+)/.exec(log)?.[1]),
  openingMs: Number(opening?.[1]),
  systemKeyboardOpeningMs: opening?.[2] === 'null' ? null : Number(opening?.[2]),
};

writeFileSync(join(OUT, 'report.json'), `${JSON.stringify(report, null, 2)}\n`);

const f = report.frames;
const k = report.keyboard;
const mark = (ok) => (ok === undefined ? '' : ok ? '✅' : '❌');
const rows = [
  ['Démarrage à froid de l\'app (médiane de 5)', `${report.coldStartMs.median} ms`, '< 2 000 ms', report.coldStartMs.median < 2000],
  ['Images au défilement : construction, 90e centile / pire', `${f['90th_percentile_frame_build_time_millis']} / ${f.worst_frame_build_time_millis} ms`, '< 16 ms', f['90th_percentile_frame_build_time_millis'] < 16],
  ['Images au défilement : rendu, 90e centile / pire', `${f['90th_percentile_frame_rasterizer_time_millis']} / ${f.worst_frame_rasterizer_time_millis} ms`, '< 16 ms', f['90th_percentile_frame_rasterizer_time_millis'] < 16],
  ['Images en retard (construction / rendu)', `${f.missed_frame_build_budget_count} / ${f.missed_frame_rasterizer_budget_count} sur ${f.frame_count}`, '—'],
  ['Mémoire de l\'app au premier écran', `${report.appMemoryMb} Mo`, '—'],
  ['Mémoire du clavier ouvert', `${report.keyboardMemoryMb} Mo`, '< 60 Mo', report.keyboardMemoryMb < 60],
  ['Appui sur une touche, 95e centile / pire', `${k.pressMs.p95} / ${k.pressMs.max} ms`, '< 16 ms', k.pressMs.p95 < 16],
  ['Ouverture du clavier (médiane)', `${k.openingMs} ms (clavier du système : ${k.systemKeyboardOpeningMs ?? '—'} ms)`, '< 300 ms, ou ≤ système + 20 %',
    k.openingMs <= Math.max(300, (k.systemKeyboardOpeningMs ?? 0) * 1.2)],
  ['Chargement du dictionnaire français', `${k.dictionaryLoadMs} ms`, '—'],
  ['Taille de l\'APK (ARM 64 bits)', `${report.apkArm64Mb} Mo`, '—'],
];
const d = report.device;
console.log(`Mesures du ${report.date} — ${d.model}, Android ${d.android}, ${d.cores} cœurs, ${d.ramMb} Mo, écran ${d.screen}\n`);
console.log('| Mesure | Résultat | Objectif | |\n|---|---|---|---|');
for (const [name, value, target, ok] of rows) console.log(`| ${name} | ${value} | ${target} | ${mark(ok)} |`);

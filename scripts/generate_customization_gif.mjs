import { spawnSync } from 'node:child_process';
import { writeFileSync } from 'node:fs';
import { cp, mkdir, mkdtemp, readFile, readdir, rename, rm } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ensureRenderer, findLove } from './dev.mjs';

const root = fileURLToPath(new URL('..', import.meta.url));
const output = join(root, 'examples', 'customization.gif');
const ffmpeg = process.env.FFMPEG || 'ffmpeg';
const monoFont = process.env.LOVE_DICEBEAR_MONO_FONT ||
  (process.platform === 'darwin' ? '/System/Library/Fonts/Menlo.ttc' : null);

function run(command, args, options) {
  const result = spawnSync(command, args, {stdio: 'inherit', ...options});
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(`${command} exited with ${result.signal || result.status}`);
}

function filtersFor(directory, steps, fps, frameCount) {
  const codeX = 374;
  const codeFont = monoFont ? 'fontfile=code-font' : 'font=monospace';
  const row = index => 42 + 21 * index;
  // Crop the avatar preview drawn by examples/catalog.lua before adding the code panel.
  const filters = [
    'fps=10', 'crop=256:256:32:32', 'scale=320:320:flags=bicubic',
    'pad=816:386:16:16:color=white', 'drawbox=x=352:y=16:w=448:h=320:color=0x17242e:t=fill',
  ];

  function draw(text, x, y, color, timing = '', font = codeFont, size = 15) {
    const filename = `text-${filters.length}.txt`;
    writeFileSync(join(directory, filename), text);
    filters.push(`drawtext=${font}:textfile=${filename}:expansion=none:` +
      `fontsize=${size}:fontcolor=${color}:x=${x}:y=${y}${timing}`);
  }

  for (const [index, step] of steps.entries()) {
    const start = step.frame / fps;
    const end = (steps[index + 1]?.frame ?? frameCount) / fps;
    const timing = `:enable='gte(t,${start.toFixed(4)})*lt(t,${end.toFixed(4)})'`;
    const names = ['seed', 'eyesVariant',
      step.collarVariant ? 'collarVariant' : 'collarProbability', step.collarVariant ? 'collarProbability' : null,
      'sceneProbability', 'backgroundColor', 'furColor', 'borderRadius', 'animation'];
    const active = step.active.split(',');
    const first = names.findIndex(name => active.includes(name));
    const last = names.findLastIndex(name => active.includes(name));
    const y = row(first + 3) - 4;
    const height = 21 * (last - first + 1);
    filters.push(`drawbox=x=367:y=${y}:w=410:h=${height}:color=0x243a49:t=fill${timing}`);
    filters.push(`drawbox=x=367:y=${y}:w=2:h=${height}:color=0x88dbc6:t=fill${timing}`);

    for (const [line, name] of names.entries()) {
      if (!name) continue;
      const value = step[name];
      const prefix = `  ${name} = `;
      const isString = value.startsWith('"');
      const color = isString ? '0xa9e6ca' : value === 'true' ? '0xd1bafa' : '0xf1c58e';
      const literal = isString ? "'" + value.slice(1, -1).replaceAll("'", "\\'") + "'" : value;
      draw(prefix, codeX, row(line + 3), '0xe7eff8', timing);
      draw(`${literal},`, codeX + 9 * prefix.length, row(line + 3), color, timing);
    }
    draw(step.caption, '176-text_w/2', 350, '0x263842', timing, 'fontfile=examples/fonts/Abel-Regular.ttf', 22);
  }

  draw("local dicebear = require('love_dicebear')", codeX, row(0), '0xd1bafa');
  draw("local svg = dicebear.generate('cats', {", codeX, row(2), '0xd1bafa');
  draw('})', codeX, row(12), '0xe7eff8');
  filters.push('split[a][b];[a]palettegen=stats_mode=diff:max_colors=192[p];' +
    '[b][p]paletteuse=dither=none:diff_mode=rectangle');
  return filters.join(',\n');
}

async function generate() {
  const { stdout, error, status } = spawnSync(ffmpeg, ['-hide_banner', '-filters'], {encoding: 'utf8'});
  if (error || status !== 0 || !stdout.includes('drawtext')) {
    throw new Error('Install FFmpeg with the drawtext filter, or set FFMPEG to its path.');
  }
  const love = await findLove();
  await ensureRenderer(root);
  await mkdir(join(root, '.dev'), {recursive: true});
  const directory = await mkdtemp(join(root, '.dev', 'customization-gif-'));
  try {
    await Promise.all(['examples', 'love_dicebear', 'love_thorvg', 'love_dicebear.lua', 'conf.lua'].map(name =>
      cp(join(root, name), join(directory, name), {recursive: true})));
    await cp(join(root, 'scripts', 'capture_customization.lua'), join(directory, 'main.lua'));
    if (monoFont) await cp(resolve(monoFont), join(directory, 'code-font'));
    const frames = join(directory, 'frames');
    await mkdir(frames);
    console.log('Capturing avatar customization in LÖVE…');
    run(love, [directory], {timeout: 60_000, env: {...process.env, LOVE_DICEBEAR_CAPTURE_DIR: frames}});

    const [[fps, frameCount], columns, ...records] = (await readFile(join(frames, 'settings.tsv'), 'utf8'))
      .trimEnd().split(/\r?\n/).map(line => line.split('\t'));
    const steps = records.map(record => Object.fromEntries(columns.map((name, index) => [name, record[index]])));
    const captured = (await readdir(frames)).filter(name => /^frame-\d+\.png$/.test(name)).length;
    if (captured !== Number(frameCount)) throw new Error(`Expected ${frameCount} frames, captured ${captured}.`);
    writeFileSync(join(directory, 'filters.txt'), filtersFor(directory, steps, Number(fps), Number(frameCount)));
    run(ffmpeg, ['-hide_banner', '-loglevel', 'error', '-filter_complex_threads', '1', '-framerate', fps,
      '-start_number', '0', '-i', 'frames/frame-%03d.png', '-filter_complex_script', 'filters.txt',
      '-loop', '0', 'customization.gif'], {cwd: directory});
    await rename(join(directory, 'customization.gif'), output);
    console.log(`Wrote ${output}`);
  } finally {
    await rm(directory, {recursive: true, force: true});
  }
}

generate().catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});

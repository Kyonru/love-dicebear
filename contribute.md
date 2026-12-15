# Contributing to love-dicebear

Use this guide to run the example, change the library, verify compatibility,
and maintain the documentation. For installation and use in a game, see the
[README](README.md) and [documentation](https://kyonru.github.io/love-dicebear/).

## Set up a checkout

```sh
git clone https://github.com/Kyonru/love-dicebear.git
cd love-dicebear
```

Use Lua 5.1, Lua 5.4, or LuaJIT for standalone tests. Install LÖVE 11.x for
rendering checks and Node.js 22 or newer for the launcher and parity tests.
Python 3.11 or newer is needed to build the documentation.

## Run the examples

Install [LÖVE 11.x](https://love2d.org/) and Node.js 22 or newer, then run:

```sh
npm run dev               # Avatar catalog and editor
npm run dev -- --dialogue # Two animated avatars in a short scene
```

This downloads the **love-thorvg v0.3.0** release for your machine, verifies its
pinned SHA256 checksum, installs the renderer and license notices in the ignored
`love_thorvg/` directory, and launches the selected example. Subsequent runs reuse the
installed renderer and work offline. An existing local renderer is preserved;
an incomplete installation reports an error instead of being overwritten.

Prebuilt packages cover macOS ARM64/x64, Linux x64, and Windows x64. Extraction
uses `unzip` on macOS/Linux or PowerShell on Windows. LÖVE itself must be
installed separately; the launcher checks `PATH`, `/Applications/love.app` on
macOS, and the standard Program Files location on Windows. Use `LOVE` to select
another executable. The example uses love-thorvg by default.

```sh
npm run setup                  # download the renderer without launching
npm run dev -- --render-test    # run native rendering checks
npm run dev -- --style lorelei  # start with a specific style
LOVE=/path/to/love npm run dev  # select a LÖVE executable (macOS/Linux)
```

To use API-rendered PNGs, including the text-based styles, run:

```sh
npm run dev -- --renderer http --style initials
npm run dev -- --renderer http --style initials --cache
```

HTTP mode needs desktop `curl` on `PATH` and skips ThorVG setup. **H** switches
renderers, **S** saves PNG in HTTP mode or SVG in local mode, and **Enter** retries
or forces an HTTP refresh. `--cache` opts into a one-day disk cache; it is off by
default. Switching back to the local renderer requires love-thorvg to be installed.

The example also shows clickable rendering controls. **C** toggles disk caching,
**T** cycles its lifetime (5 minutes, 1 hour, or 24 hours), **Enter** refreshes
from the server, and **Delete** clears the current URL from the cache while
keeping the preview. The panel reports whether the image came from the network
or disk cache. Cache controls become available in HTTP mode.

No `npm install` is needed to launch: the dev script uses Node's built-in APIs.
Run `npm ci --ignore-scripts` when you want the JavaScript reference used by
`npm test`. For a previously downloaded release ZIP, set `LOVE_THORVG_ARCHIVE`
to its path; the same pinned checksum is checked. The launcher does not watch
files or hot-reload; restart it after editing Lua.

## Regenerate the README GIF

With LÖVE and FFmpeg with the `drawtext` filter installed, run
`npm run gif:customization` to rebuild `examples/customization.gif`. The script
opens the catalog in LÖVE, applies the edits in `scripts/capture_customization.lua`,
and builds the code panel from the recorded settings. Set
`LOVE_DICEBEAR_MONO_FONT` to a monospace font file to override the default or
supply one when FFmpeg cannot find a system monospace font.

## Run tests and update styles

```sh
lua tests/run.lua
lua tests/adapter.lua
lua tests/animation.lua
lua tests/save.lua
lua tests/editor.lua
lua tests/http_url.lua
lua tests/http.lua
lua tests/http_worker.lua
npm ci --ignore-scripts
npm test
npm run test:dev
love . --test
love . --editor-test  # editor UI/input/save smoke test; no renderer needed
love . --render-test  # requires love_thorvg/
love . --catalog-render-test  # all 63 with SVG font support; otherwise 61
love . --animation-test  # all 21 animated styles through love-thorvg 0.3.0
love . --font-test  # text pixels, shared ownership, and missing-font errors
love . --http-test  # opt-in live API download, draw, save, and disk-cache test
```

Node is used for the development launcher and JavaScript reference comparison;
it is not needed by either runtime renderer.
Set `LUA=luajit` to run the parity suite with another Lua executable, or
`LOVE=/path/to/love npm test` to compare SVGs generated inside LÖVE.

The parity suite covers all bundled styles and their variant selections, Unicode seeds, weights, visibility,
palette filtering, XML escaping, and transforms. The native smoke suite checks
all 53 Bottts variants; the catalog smoke suite checks all 63 styles with an
SVG-font-capable renderer (61 otherwise), then resizes and releases each document. It also generates a
`catalog-smoke.png` contact sheet in the LÖVE save directory. These are not
pixel-by-pixel comparisons with another SVG renderer. The 1.x baseline of 7,096 parity cases
also passed inside LÖVE/LuaJIT; `npm test` reports the current catalog total. To test one style, run `npm test -- lorelei`.
Native checks passed against love-thorvg commit
`02bc96e9c63f50a99beba371534fd06a14aae407` on macOS ARM64.

Run `python3 scripts/import_style.py` to regenerate the Lua artwork from the
vendored JSON. Do not edit the generated style directly. Review licensing and
parity before changing the upstream pin.

Code is MIT licensed. Artwork licenses vary by style; see
[STYLES.md](STYLES.md) and [THIRD_PARTY.md](THIRD_PARTY.md).
This is an independent Lua port.

## Build the documentation

```sh
python3 -m venv .venv-docs
source .venv-docs/bin/activate
python -m pip install -r requirements-docs.txt
python scripts/prepare_docs.py
zensical serve
```

On Windows, use `python` and activate with `.venv-docs\Scripts\activate`
in Command Prompt. Preview the site at the URL printed by Zensical.

Before submitting documentation changes, run:

```sh
python scripts/prepare_docs.py
zensical build --clean --strict
```

Edit guides in `docs/` and navigation in `zensical.toml`. The preparation script
copies the canonical style catalog and third-party notices into the site;
do not edit their generated copies. Pull requests build the docs, and pushes
to `main` deploy GitHub Pages. See [documentation maintenance](docs/documentation.md)
for the full publishing setup.

## Package and publish a release

The Release workflow checks the library version on every push to `main`. It
publishes an unpublished stable version after the tests pass. The library
ships as one portable archive without native dependencies.

1. Set `version` in `love_dicebear/init.lua` to the intended release version.
2. Update the guides for any API changes and run the relevant tests above.
3. Validate and inspect a local package (replace `v2.0.0` with your version):

   ```sh
   python3 tests/release.py
   python3 scripts/package_release.py --version v2.0.0
   ```

4. Push or merge the release commit to `main`. The workflow creates the tag
   and publishes the archive. If tests fail, push the fixes with the same
   version to retry publication.

You can also dispatch **Release** on `main` or push an explicit tag that matches
the Lua version with a leading `v`. Use an explicit tag such as `v2.1.0-rc.1`
to publish a prerelease.

The packager writes `dist/love-dicebear-<version>.zip` and `dist/SHA256SUMS`.
The ZIP includes the Lua entry point, all runtime Lua modules and styles,
required license notices, an installation README, and `VERSION`. Adapter code
is included, but love-thorvg binaries, curl, tests, examples, source JSON,
Node dependencies, and development tooling are excluded. Builds use stable
paths, timestamps, permissions, and ordering for repeatable archives.

The release workflow reuses the test workflow, then verifies the archive
checksum before uploading it to GitHub Releases. Notes identify the bundled
catalog and highlight style additions, removals, features, fixes, and performance
changes since the previous stable tag. Use `feat:`, `fix:`, or `perf:` subjects
that describe the user-visible change so it can appear in the summary.
To add a one-sentence AI overview, set the repository Actions secret
`RELEASE_NOTES_OPENAI_API_KEY` to an OpenAI API key. The optional step sends only
the selected bullets to the API. The factual notes still publish if the key is
absent or the API call fails.

Only the publishing job has repository write permissions. The workflow skips
published versions and preserves existing tags. If publication fails after the
workflow creates a draft, rerun the failed job on the same commit to resume it.

## Automated catalog updates

The **Update DiceBear catalog** workflow checks stable `dicebear/styles` tags
monthly on the first day at 09:23 UTC. You can also run it from the Actions tab.
It imports the newest tagged catalog when that tag advances the bundled version.

The bot opens or refreshes one PR on `automation/dicebear-catalog`. It records
the tag version in `vendor/dicebear-styles.version` and its exact commit in
`vendor/dicebear-styles.commit`. The bot copies the original JSON bytes,
regenerates Lua modules and `STYLES.md`, updates attribution links and the
README badge, and removes deleted styles. Release notes show the recorded
DiceBear version and link to its commit. The development-only DiceBear Core
reference has its own pin.

love-dicebear keeps its own version for library fixes and features. Catalog
updates increment the corresponding part of that version once, using the
highest part that changed upstream. From love-dicebear `2.1.0` with DiceBear
`11.1.0`, importing DiceBear `11.1.1`, `11.2.0`, or `12.0.0` would produce
love-dicebear `2.1.1`, `2.2.0`, or `3.0.0` respectively. The PR carries the
`update` label and the matching `patch`, `minor`, or `major` label.

Enable **Settings → Actions → General → Workflow permissions → Allow GitHub
Actions to create and approve pull requests**. The workflow uses `GITHUB_TOKEN`;
no personal token or additional secret is needed. The workflow must be merged
into `main` before its schedule and manual dispatch are available.

Bot-created PR events do not trigger other workflows with `GITHUB_TOKEN`, so the
bot explicitly dispatches **Test** and **Documentation** on its branch. A failed
Test run for the PR's current commit adds a `catalog checks failed` label and a
comment linking to the run. A passing Test run clears the label and updates the
same comment. Review failed jobs before merging. A new upstream feature may
require Lua changes on the bot branch. Require the test checks in branch
protection if merges must be prevented when validation fails.

Merging the catalog PR pushes the new library version to `main`, which starts
the same Release workflow used for library fixes and features. Tag creation
and publication happen in that workflow.

To reproduce an update locally, check out `dicebear/styles` separately and run:

```sh
python3 scripts/update_catalog.py --upstream /path/to/dicebear-styles
python3 tests/catalog_update.py
npm test
```

## Submit changes

Keep changes focused and describe the behavior they change. Include the checks
you ran and any limitations. Update the relevant guides when changing the
public API, example controls, or supported options. Preserve upstream notices
and verify parity when modifying generated output or updating style definitions.

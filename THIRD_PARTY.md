# Third-party notices

All bundled definitions and generated artwork retain their own license metadata.
See [STYLES.md](STYLES.md) for each style's creator, license, and immutable source
URL. The MIT code license does not replace these artwork licenses. Generated
SVGs include the corresponding attribution and license metadata.

## Bottts artwork

Bottts by **Pablo Stanley**, https://bottts.com/ — free for personal and
commercial use, as stated in the upstream definition's license metadata.
The original metadata is retained in `vendor/bottts.json`, the generated Lua
module, and every generated SVG.

Source: https://github.com/dicebear/styles/blob/5e0ecf9b325c3bbfaae192451232aa491bdff454/src/bottts.json

The vendored JSON is unmodified. `scripts/import_style.py` converts it to a Lua
table, preserving SVG attribute order. Its SHA256 is recorded in the generated
file. This artwork has its own license; the repository's MIT license does not
replace it.

## DiceBear algorithms

The random generator, option resolution, and SVG composition are adapted from
DiceBear Core 10.7.0, copyright (c) 2026 Florian Körner, MIT licensed.
Animation timeline interpretation and SVG keyframe compilation follow
DiceBear Core 11.0.0. Minimum palette contrast rules follow Core 11.2.0.
The complete MIT notice is in `vendor/DICEBEAR-LICENSE`.

Reference: https://github.com/dicebear/dicebear and
https://www.dicebear.com/create-styles/implement-dicebear-core/

love-thorvg is an optional, separately installed dependency. Retain its own
MIT and ThorVG notices when distributing its binaries.

## Unicode data

The initials implementation uses generated Unicode 17.0 letter/mark categories
and uppercase mappings. See `vendor/UNICODE-LICENSE`. The generation script uses
Node's Unicode implementation only at development time; the resulting tables
are bundled for consistent behavior across Lua runtimes.

## Example font (not included in library ZIPs)

`examples/fonts/Abel-Regular.ttf` is Abel Regular by MADType, distributed under
the SIL Open Font License 1.1. The complete notice is in `examples/fonts/OFL.txt`.
Source: https://github.com/google/fonts/tree/main/ofl/abel

This font is used only by the optional SVG text example and native rendering
tests. Applications supply and license their own fonts; the runtime library
does not bundle or download one.

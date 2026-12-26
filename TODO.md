# TODO

Functional work on `unicode`. Release history is in `CHANGELOG.md`.

## Open

* [ ] **Return errors instead of raising on bad input** — nearly every public `Unicode` function raises `FunctionClauseError` or `ArgumentError` on `nil`, atoms or out-of-range integers, and a few (`emoji?/1`, `digits?/1`, `numeric?/1`) return `false` for some of these instead. Settling one contract changes return types across the API, so it is a 3.0 change.

* [ ] **Move value attributes above the first function** — 126 value attributes across 34 files are defined after the first function, against house style, most in `lib/utils.ex` (43), `lib/unicode/character_name.ex` (13), `lib/unicode/property.ex` (9) and two in each `lib/unicode/property/*.ex`. `lib/unicode.ex` was done in 2.2.1.

* [ ] **Write functions and `if`s in block form** — 55 `def`/`defp`/`defmacro` and 9 `if` expressions in `lib/` and `mix/` use the keyword `do:` form, against house style; most are in `lib/unicode/validation/utf8.ex` and `lib/utils.ex`, and some are code samples in moduledocs.

## Done

* [x] **Invalid UTF-8 no longer raises** — lookups skip invalid bytes, boolean functions return `false` and `unaccent/1` keeps the bytes. 2026-12-27, v2.2.2.

* [x] **Script statistics on multi-script graphemes** — `script_statistic/1` no longer raises on a grapheme spanning several scripts. 2026-12-15, v2.2.1.

* [x] **`InCB` out of the binary properties** — `Indic_Conjunct_Break` is no longer reported as `:incb`. 2026-12-15, v2.2.1.

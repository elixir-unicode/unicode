# Unicode

![Build status](https://github.com/elixir-unicode/unicode/actions/workflows/ci.yml/badge.svg)
[![Hex.pm](https://img.shields.io/hexpm/v/unicode.svg)](https://hex.pm/packages/unicode)
[![Hex.pm](https://img.shields.io/hexpm/dw/unicode.svg?)](https://hex.pm/packages/unicode)
[![Hex.pm](https://img.shields.io/hexpm/dt/unicode.svg?)](https://hex.pm/packages/unicode)
[![Hex.pm](https://img.shields.io/hexpm/l/unicode.svg)](https://hex.pm/packages/unicode)

Functions to introspect the [Unicode](https://unicode.org) Character Database: the script, block, category and properties of a codepoint or a string, the codepoints that carry each property value, character names, and guards, all built on Unicode 18.0.

Elixir strings are UTF-8 encoded Unicode binaries. It is tempting to check them as if they were ASCII, for example with `codepoint in ?a..?z` to find a lowercase letter, but that defines the script domain as the programmer sees fit rather than as Unicode does. The Elixir standard library provides no introspection beyond what casing needs (`String.downcase/1`, `String.upcase/1`, `String.capitalize/1`), and this library aims to *fill in the blanks*.

## Features

* **Property lookups** — the script, block, general category, properties and every other Unicode Character Database property of a codepoint or a string, such as `Unicode.script/1` and `Unicode.properties/1`.

* **Property enumeration** — the codepoint ranges that carry each value of a property, such as `Unicode.Script.scripts/0` and `Unicode.Block.blocks/0`.

* **Character classes** — boolean tests such as `Unicode.alphabetic?/1`, `Unicode.emoji?/1` and `Unicode.uppercase?/1`, and a `?` function for every binary property in `Unicode.Property`.

* **Character names** — `Unicode.CharacterName.to_name/1` and `Unicode.CharacterName.to_codepoint/2`, including name aliases such as `LF`.

* **Guards** — `Unicode.Guards` provides guards such as `is_upper/1` and `is_lower/1` for use in function heads. They were the separate `unicode_guards` library before version 2.0.

* **Script statistics** — `Unicode.script_statistic/1` and `Unicode.script_dominance/1` report which scripts a string is written in, and which dominates.

* **Validation** — `Unicode.replace_invalid/3` replaces invalid UTF-8, UTF-16 or UTF-32 sequences with a replacement character.

* **Transformations** — `Unicode.unaccent/1` removes diacritical marks from a string.

* **Safe on untrusted text** — no function raises on a string that is not valid UTF-8: lookups skip the invalid bytes and boolean tests return `false`.

## Supported Elixir and OTP versions

Unicode supports **Elixir 1.17** and later on **OTP 26** and later.

## Installation

The package can be installed by adding `unicode` to your list of dependencies in `mix.exs`:

<!-- BEGIN: VERSION -->
```elixir
def deps do
  [
    {:unicode, "~> 2.2"}
  ]
end
```
<!-- END: VERSION -->

## Quick start

```elixir
iex> Unicode.script(?ä)
:latin

iex> Unicode.block("äA")
[:latin_1_supplement, :basic_latin]

iex> Unicode.category(?🧐)
:So

iex> Unicode.uppercase?("ABC")
true

iex> Unicode.script_dominance("Tokyo is the capital of 日本")
[latin: {0, 19}, common: {5, 5}, han: {24, 2}]
```

## Unicode version

As of version 2.1.0, [Unicode 18.0](https://www.unicode.org/versions/Unicode18.0.0/) forms the underlying data. Unicode 18.0 was released on 16 September 2026 and the data is taken from the final release. The previous release, [unicode 2.0.0](https://hex.pm/packages/unicode/2.0.0), was built on Unicode 17.0.

## Using the library

The following is a partial list of the functions in the library. See the documentation of each module for the rest.

### Codepoint ranges

These functions return the codepoints of each value of a property as a list of 2-tuples:

* `Unicode.Block.blocks/0` — the codepoints of each block.

* `Unicode.Script.scripts/0` — the codepoints of each script.

* `Unicode.GeneralCategory.categories/0` — the codepoints of each general category.

* `Unicode.CanonicalCombiningClass.combining_classes/0` — the codepoints of each canonical combining class.

* `Unicode.GraphemeClusterBreak.grapheme_breaks/0` — the codepoints of each grapheme cluster break value.

* `Unicode.LineBreak.line_breaks/0` — the codepoints of each line break value.

* `Unicode.SentenceBreak.sentence_breaks/0` — the codepoints of each sentence break value.

* `Unicode.IndicSyllabicCategory.indic_syllabic_categories/0` — the codepoints of each Indic syllabic category.

* `Unicode.Property.properties/0` — the codepoints of each binary property.

### Introspection of codepoints and strings

These functions return the script, block, category and properties of a codepoint, or a list of them for a string:

```elixir
iex> Unicode.script(?خ)
:arabic

iex> Unicode.script(?अ)
:devanagari

iex> Unicode.block(?A)
:basic_latin

iex> Unicode.category(?ä)
:Ll

iex> Unicode.properties(0x1BF0)
[
  :alphabetic,
  :case_ignorable,
  :grapheme_extend,
  :id_continue,
  :other_alphabetic,
  :xid_continue
]

iex> Unicode.properties(?+)
[:grapheme_base, :math, :pattern_syntax]

iex> Unicode.properties("a1+")
[
  [
    :alphabetic,
    :ascii_hex_digit,
    :cased,
    :changes_when_casemapped,
    :changes_when_titlecased,
    :changes_when_uppercased,
    :grapheme_base,
    :hex_digit,
    :id_continue,
    :id_start,
    :lowercase,
    :xid_continue,
    :xid_start
  ],
  [
    :ascii_hex_digit,
    :emoji,
    :emoji_component,
    :grapheme_base,
    :hex_digit,
    :id_continue,
    :xid_continue
  ],
  [:grapheme_base, :math, :pattern_syntax]
]
```

### Character classes

These functions test codepoints and strings against a property and return a boolean:

* `Unicode.alphabetic?/1` — alphabetic characters in any script.

* `Unicode.alphanumeric?/1` — alphabetic characters and decimal digits.

* `Unicode.digits?/1` — decimal digits.

* `Unicode.numeric?/1` — any numeric character, including fractions and numerals.

* `Unicode.emoji?/1` — emoji.

* `Unicode.math?/1` — mathematical symbols.

* `Unicode.cased?/1` — characters that have case.

* `Unicode.lowercase?/1` — lowercase characters.

* `Unicode.uppercase?/1` — uppercase characters.

Any known property can be called as a function, `Unicode.Property.<property_name>(codepoint_or_string)`, or as `Unicode.Property.<property_name>?(codepoint_or_string)` to return a boolean.

### Transformations

`Unicode.unaccent/1` transforms a string towards the Latin-1 alphabet by removing diacritical marks. It is not a full transformation, which [unicode_transform](https://hex.pm/packages/unicode_transform) provides.

```elixir
iex> Unicode.unaccent("Et Ça sera sa moitié.")
"Et Ca sera sa moitie."
```

## Related libraries

These libraries build on this one:

* **[unicode_set](https://hex.pm/packages/unicode_set)** — parses and matches [Unicode sets](https://unicode.org/reports/tr35/#Unicode_Sets).

* **[unicode_string](https://hex.pm/packages/unicode_string)** — splits strings into words and sentences with the [Unicode segmentation](https://unicode.org/reports/tr29/) algorithm.

* **[unicode_transform](https://hex.pm/packages/unicode_transform)** — implements [Unicode transforms](https://unicode.org/reports/tr35/tr35-general.html#Transforms).

* **[unicode_idna](https://hex.pm/packages/unicode_idna)** — processes internationalised domain names with UTS #46.

* **[unicode_unihan](https://hex.pm/packages/unicode_unihan)** — looks up the Unihan database of CJK ideographs.

## Acknowledgements

The information functions are heavily inspired by [@qqwy's elixir-unicode package](https://github.com/Qqwy/elixir-unicode), and some of that package's doctests are included for compatibility with its API. That work was originally published under the `:unicode` package name on hex and is now replaced by this library.

## Documentation

* **[Introduction](https://hexdocs.pm/unicode/introduction.html)** — a tour of the API: looking up a property, enumerating one, character names, guards and working with text.

The full documentation is on [HexDocs](https://hexdocs.pm/unicode).

## License

Unicode is released under the Apache License 2.0, and the Unicode data files it ships are distributed under the Unicode License v3. See [LICENSE.md](https://github.com/elixir-unicode/unicode/blob/v2.2.2/LICENSE.md).

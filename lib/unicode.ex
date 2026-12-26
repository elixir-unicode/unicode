defmodule Unicode do
  @moduledoc """
  Functions to introspect the Unicode character database and
  to provide fast codepoint lookups for scripts, blocks,
  categories and properties.

  ### Invalid UTF-8

  A string holding bytes that are not valid UTF-8 never raises.
  Functions that look up the codepoints of a string, such as
  `Unicode.script/1`, skip the invalid bytes, and functions that
  test a string, such as `Unicode.alphabetic?/1`, return `false`.
  Use `String.valid?/1` to detect such a string, or
  `Unicode.replace_invalid/3` to repair it.

  """
  alias Unicode.Utils

  @data_dir Path.join(__DIR__, "../data") |> Path.expand()

  # Derived from the version header of `blocks.txt` rather than hardcoded. The `@external_resource`
  # is essential: without it Mix has no idea this module depends on the data file and will not
  # recompile when `data/` is updated, leaving `version/0` silently reporting the previous release.
  @blocks_path Path.join(@data_dir, "blocks.txt")
  @external_resource @blocks_path

  @version @blocks_path
           |> File.read!()
           |> String.split("\n")
           |> Enum.at(0)
           |> String.replace("# Blocks-", "")
           |> String.replace(".txt", "")
           |> String.split(".")
           |> Enum.map(&String.to_integer/1)
           |> List.to_tuple()

  @all [{0x0, 0x10FFFF}]

  @typedoc "A codepoint is an integer representing a Unicode character"
  @type codepoint :: non_neg_integer

  @typedoc "A codepoint or a string"
  @type codepoint_or_string :: codepoint | String.t()

  @typedoc "Unicode UTF encodings"
  @type encoding :: :utf8 | :utf16 | :utf16be | :utf16le | :utf32 | :utf32be | :utf32le

  @typedoc """
  A Unicode script name.

  Delegates to `t:Unicode.Script.t/0`, which is generated from the script data at compile time so
  that new scripts in each Unicode release are picked up automatically.
  """
  @type script :: Unicode.Script.t()

  @doc false
  def data_dir do
    @data_dir
  end

  @doc """
  Returns the version of Unicode in use.

  ### Returns

  * The Unicode version as a 3-tuple of integers in the form `{major, minor, patch}`.

  ### Examples

      iex> Unicode.version()
      {18, 0, 0}

  """
  def version do
    @version
  end

  @doc """
  Ensures that a binary is valid UTF encoded.

  The string is validated by replacing any invalid UTF
  bytes or incomplete sequences with a replacement string.

  ### Arguments

  * `binary` is any sequence of bytes.

  * `encoding` is any UTF encoding being one of
    `:utf8`, `:utf16`, `:utf16be`, `:utf16le`, `:utf32`, `:utf32be` or
    `:utf32le`. The default is `:utf8`.

  * `replacement` is any string that will be used to replace
    invalid UTF-8 bytes or incomplete sequences. The default
    is `"�"`.

  ### Returns

  * A valid UTF binary that may or may not include
    replacements for invalid UTF. If `encoding` is `:utf8`
    then the return type is a `t:String.t/0`.

  ### Notes

  * `Unicode.replace_invalid(string, :utf8)` will delegate to
    `String.replace_invalid/2` where available, which is from
    Elixir 1.16 onwards.

  ### Examples

      iex> Unicode.replace_invalid(<<"foo", 0b11111111, "bar">>, :utf8)
      "foo�bar"

  """
  @doc since: "1.18.0"
  @spec replace_invalid(binary :: binary(), encoding :: encoding(), replacement :: String.t()) ::
          binary()
  def replace_invalid(binary, encoding \\ :utf8, replacement \\ "�")

  if Code.ensure_loaded?(String) && function_exported?(String, :replace_invalid, 2) do
    def replace_invalid(binary, :utf8, replacement) do
      String.replace_invalid(binary, replacement)
    end
  end

  def replace_invalid(binary, encoding, replacement)
      when encoding in [:utf8, :utf16, :utf16be, :utf16le, :utf32, :utf32be, :utf32le] do
    Unicode.Validation.replace_invalid(binary, encoding, replacement)
  end

  @doc """
  Returns a map of aliases mapping
  property names to a module that
  serves that property.

  ### Returns

  * A map of property names to the module that serves that property.

  ### Examples

      iex> Unicode.property_servers() |> Map.get("script")
      Unicode.Script

  """
  def property_servers do
    Unicode.Property.servers()
  end

  @doc """
  Returns the module that serves a property.

  This resolves a property named at runtime — from configuration, a query, or a Unicode set
  expression — to the module holding its data, from where its values and codepoint ranges can be
  read. The name is matched the same way property values are: case, whitespace, `-` and `_` are
  ignored, and both the short and long forms of a name resolve.

  ### Arguments

  * `property` is a property name or alias as a string, such as `"sc"` or `"Script"`.

  ### Returns

  * `{:ok, module}` where `module` serves the property, or

  * `:error` if the property is not known.

  ### Examples

      iex> Unicode.fetch_property("sc")
      {:ok, Unicode.Script}

      iex> Unicode.fetch_property("General_Category")
      {:ok, Unicode.GeneralCategory}

      iex> Unicode.fetch_property("not a property")
      :error

  """
  @doc since: "2.2.0"
  @spec fetch_property(String.t()) :: {:ok, module()} | :error
  def fetch_property(property) when is_binary(property) do
    Map.fetch(property_servers(), Utils.downcase_and_remove_whitespace(property))
  end

  @doc """
  Returns the module that serves a property.

  The same lookup as `fetch_property/1`, for when a missing property is not an error worth
  matching on.

  ### Arguments

  * `property` is a property name or alias as a string, such as `"sc"` or `"Script"`.

  ### Returns

  * The module that serves the property, or

  * `nil` if the property is not known.

  ### Examples

      iex> Unicode.get_property("scx")
      Unicode.ScriptExtensions

      iex> Unicode.get_property("not a property")
      nil

  """
  @doc since: "2.2.0"
  @spec get_property(String.t()) :: module() | nil
  def get_property(property) when is_binary(property) do
    Map.get(property_servers(), Utils.downcase_and_remove_whitespace(property))
  end

  @doc """
  Returns the Unicode category for a codepoint or a list of
  categories for a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * In the case of a single codepoint, an atom representing
    one of the categories listed below.

  * In the case of a string, a list representing the
    category for each codepoint in the string.

  ### Notes

  These categories match the names of the Unicode character
  classes used in various regular expression engines and in
  Unicode Sets.  The full list of categories is:

  | Category	| Matches	                |
  | --------- | ----------------------- |
  | :C	      | Other	                  |
  | :Cc	      | Control	                |
  | :Cf	      | Format	                |
  | :Cn	      | Unassigned	            |
  | :Co	      | Private use	            |
  | :Cs	      | Surrogate	              |
  | :L	      | Letter	                |
  | :Ll	      | Lower case letter	      |
  | :Lm	      | Modifier letter	        |
  | :Lo	      | Other letter	          |
  | :Lt	      | Title case letter	      |
  | :Lu	      | Upper case letter	      |
  | :M	      | Mark	                  |
  | :Mc	      | Spacing mark	          |
  | :Me	      | Enclosing mark	        |
  | :Mn	      | Non-spacing mark	      |
  | :N	      | Number	                |
  | :Nd	      | Decimal number	        |
  | :Nl	      | Letter number	          |
  | :No	      | Other number	          |
  | :P	      | Punctuation	            |
  | :Pc	      | Connector punctuation	  |
  | :Pd	      | Dash punctuation	      |
  | :Pe	      | Close punctuation	      |
  | :Pf	      | Final punctuation	      |
  | :Pi	      | Initial punctuation	    |
  | :Po	      | Other punctuation	      |
  | :Ps	      | Open punctuation	      |
  | :S	      | Symbol	                |
  | :Sc	      | Currency symbol	        |
  | :Sk	      | Modifier symbol	        |
  | :Sm	      | Mathematical symbol	    |
  | :So	      | Other symbol	          |
  | :Z	      | Separator	              |
  | :Zl	      | Line separator	        |
  | :Zp	      | Paragraph separator	    |
  | :Zs	      | Space separator	        |

  Note too that the group level categories like `:L`,
  `:M`, `:S` and so on are not assigned to any codepoint.
  They can only be identified by combining the results
  for each of the subsidiary categories.

  ### Examples

      iex> Unicode.category ?ä
      :Ll

      iex> Unicode.category ?A
      :Lu

      iex> Unicode.category ?🧐
      :So

      iex> Unicode.category ?+
      :Sm

      iex> Unicode.category ?1
      :Nd

      iex> Unicode.category "äA"
      [:Ll, :Lu]

  """
  @spec category(codepoint_or_string) :: atom | [atom, ...]
  defdelegate category(codepoint_or_string), to: Unicode.GeneralCategory

  @doc """
  Returns the script name of a codepoint
  or the list of script names for each codepoint
  in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * In the case of a single codepoint, an atom
    script name.

  * In the case of a string, a list of atom
    script names for each codepoint in the
    `codepoint_or_string`.

  ### Examples

      iex> Unicode.script ?ä
      :latin

      iex> Unicode.script ?خ
      :arabic

      iex> Unicode.script ?अ
      :devanagari

      iex> Unicode.script ?א
      :hebrew

      iex> Unicode.script ?Ж
      :cyrillic

      iex> Unicode.script ?δ
      :greek

      iex> Unicode.script ?ก
      :thai

      iex> Unicode.script ?ယ
      :myanmar

  """
  @spec script(codepoint_or_string) :: script() | [script(), ...]
  defdelegate script(codepoint_or_string), to: Unicode.Script

  @doc """
  Returns the block name of a codepoint
  or the list of block names for each codepoint
  in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * In the case of a single codepoint, an atom
    block name.

  * In the case of a string, a list of atom
    block names for each codepoint in the
    `codepoint_or_string`.

  ### Examples

      iex> Unicode.block ?ä
      :latin_1_supplement

      iex> Unicode.block ?A
      :basic_latin

      iex> Unicode.block "äA"
      [:latin_1_supplement, :basic_latin]

  """
  @spec block(codepoint_or_string) :: atom | [atom, ...]
  defdelegate block(codepoint_or_string), to: Unicode.Block

  @doc """
  Returns the bidi class of a codepoint
  or the list of bidi classes for each codepoint
  in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * In the case of a single codepoint, an atom
    bidi class name.

  * In the case of a string, a list of atom
    bidi class names for each codepoint in the
    `codepoint_or_string`.

  ### Notes

  This is the Unicode `Bidi_Class` property
  (see [UAX #44](https://www.unicode.org/reports/tr44/) and
  [UAX #9](https://www.unicode.org/reports/tr9/)). Codepoints
  without an explicit assignment default to `:l`
  (Left_To_Right).

  ### Examples

      iex> Unicode.bidi_class ?A
      :l

      iex> Unicode.bidi_class ?0
      :en

      iex> Unicode.bidi_class 0x05D0
      :r

      iex> Unicode.bidi_class 0x0627
      :al

      iex> Unicode.bidi_class "abא"
      [:l, :r]

  """
  @doc since: "1.22.0"
  @spec bidi_class(codepoint_or_string) :: atom | [atom, ...]
  defdelegate bidi_class(codepoint_or_string), to: Unicode.BidiClass

  @doc """
  Returns the joining type of a codepoint
  or the list of joining types for each codepoint
  in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * In the case of a single codepoint, an atom
    joining type name.

  * In the case of a string, a list of atom
    joining type names for each codepoint in the
    `codepoint_or_string`.

  ### Notes

  This is the Unicode `Joining_Type` property
  (see [UAX #44](https://www.unicode.org/reports/tr44/)).
  Codepoints without an explicit assignment default to
  `:u` (Non_Joining).

  ### Examples

      iex> Unicode.joining_type ?A
      :u

      iex> Unicode.joining_type 0x0640
      :c

      iex> Unicode.joining_type 0x0628
      :d

      iex> Unicode.joining_type 0x200D
      :c

  """
  @doc since: "1.22.0"
  @spec joining_type(codepoint_or_string) :: atom | [atom, ...]
  defdelegate joining_type(codepoint_or_string), to: Unicode.JoiningType

  @doc """
  Returns the `Joining_Group` of a codepoint or the list of joining groups for
  each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, a single atom joining group name. Codepoints that are not cursively joined return `:no_joining_group`.

  * For a string, a list of atom joining group names.

  ### Examples

      iex> Unicode.joining_group(0x0628)
      :beh

      iex> Unicode.joining_group(?A)
      :no_joining_group

  """
  @doc since: "2.1.0"
  @spec joining_group(codepoint_or_string) :: atom | [atom, ...]
  defdelegate joining_group(codepoint_or_string), to: Unicode.JoiningGroup

  @doc """
  Returns the `Age` (the Unicode version in which a codepoint was first assigned)
  of a codepoint, or the list of ages for each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, a single atom version number. Unassigned codepoints return `:unassigned`.

  * For a string, a list of atom version numbers.

  ### Examples

      iex> Unicode.age(?A)
      :"1.1"

      iex> Unicode.age(0x0378)
      :unassigned

  """
  @doc since: "2.1.0"
  @spec age(codepoint_or_string) :: atom | [atom, ...]
  defdelegate age(codepoint_or_string), to: Unicode.Age

  @doc """
  Returns the `Numeric_Type` of a codepoint or the list of numeric types for each
  codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, one of `:decimal`, `:digit`, `:numeric` or `:none`.

  * For a string, a list of atom numeric types.

  ### Examples

      iex> Unicode.numeric_type(?1)
      :decimal

      iex> Unicode.numeric_type(?A)
      :none

  """
  @doc since: "2.1.0"
  @spec numeric_type(codepoint_or_string) :: atom | [atom, ...]
  defdelegate numeric_type(codepoint_or_string), to: Unicode.NumericType

  @doc """
  Returns the `Numeric_Value` of a codepoint, or the list of numeric values for
  each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, the numeric value as an integer, a `{numerator, denominator}` tuple for fractions, or `nil` if the codepoint has no numeric value.

  * For a string, a list of numeric values.

  ### Examples

      iex> Unicode.numeric_value(?7)
      7

      iex> Unicode.numeric_value(?½)
      {1, 2}

      iex> Unicode.numeric_value(?A)
      nil

  """
  @doc since: "2.1.0"
  @spec numeric_value(codepoint_or_string) ::
          Unicode.NumericValue.value() | [Unicode.NumericValue.value(), ...]
  defdelegate numeric_value(codepoint_or_string), to: Unicode.NumericValue

  @doc """
  Returns the `Decomposition_Type` of a codepoint or the list of decomposition
  types for each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, an atom decomposition type, or `:none` if the codepoint has no decomposition mapping.

  * For a string, a list of atom decomposition types.

  ### Examples

      iex> Unicode.decomposition_type(0x00A0)
      :nobreak

      iex> Unicode.decomposition_type(?A)
      :none

  """
  @doc since: "2.1.0"
  @spec decomposition_type(codepoint_or_string) :: atom | [atom, ...]
  defdelegate decomposition_type(codepoint_or_string), to: Unicode.DecompositionType

  @doc """
  Returns the `Hangul_Syllable_Type` of a codepoint or the list of types for each
  codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, one of `:l`, `:v`, `:t`, `:lv`, `:lvt` or `:na`.

  * For a string, a list of atom hangul syllable types.

  ### Examples

      iex> Unicode.hangul_syllable_type(0xAC00)
      :lv

      iex> Unicode.hangul_syllable_type(?A)
      :na

  """
  @doc since: "2.1.0"
  @spec hangul_syllable_type(codepoint_or_string) :: atom | [atom, ...]
  defdelegate hangul_syllable_type(codepoint_or_string), to: Unicode.HangulSyllableType

  @doc """
  Returns the `Indic_Positional_Category` of a codepoint or the list of
  categories for each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, an atom positional category, or `:na` if the property does not apply.

  * For a string, a list of atom positional categories.

  ### Examples

      iex> Unicode.indic_positional_category(0x0903)
      :right

      iex> Unicode.indic_positional_category(?A)
      :na

  """
  @doc since: "2.1.0"
  @spec indic_positional_category(codepoint_or_string) :: atom | [atom, ...]
  defdelegate indic_positional_category(codepoint_or_string), to: Unicode.IndicPositionalCategory

  @doc """
  Returns the `Vertical_Orientation` of a codepoint or the list of orientations
  for each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, one of `:u`, `:r`, `:tu` or `:tr`. Codepoints without an explicit assignment return `:r`.

  * For a string, a list of atom orientations.

  ### Examples

      iex> Unicode.vertical_orientation(0x3042)
      :u

      iex> Unicode.vertical_orientation(?A)
      :r

  """
  @doc since: "2.1.0"
  @spec vertical_orientation(codepoint_or_string) :: atom | [atom, ...]
  defdelegate vertical_orientation(codepoint_or_string), to: Unicode.VerticalOrientation

  @doc """
  Returns the `Bidi_Paired_Bracket_Type` of a codepoint or the list of types for
  each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, `:open`, `:close` or `:none`.

  * For a string, a list of atom types.

  ### Examples

      iex> Unicode.bidi_paired_bracket_type(?\\()
      :open

      iex> Unicode.bidi_paired_bracket_type(?A)
      :none

  """
  @doc since: "2.1.0"
  @spec bidi_paired_bracket_type(codepoint_or_string) :: atom | [atom, ...]
  defdelegate bidi_paired_bracket_type(codepoint_or_string), to: Unicode.BidiPairedBracketType

  @doc """
  Returns the `NFC_Quick_Check` value of a codepoint or the list of values for
  each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, `:no`, `:maybe` or the default `:yes`.

  * For a string, a list of atom values.

  ### Examples

      iex> Unicode.nfc_quick_check(?A)
      :yes

      iex> Unicode.nfc_quick_check(0x0300)
      :maybe

  """
  @doc since: "2.1.0"
  @spec nfc_quick_check(codepoint_or_string) :: atom | [atom, ...]
  defdelegate nfc_quick_check(codepoint_or_string), to: Unicode.NfcQuickCheck

  @doc """
  Returns the `NFD_Quick_Check` value of a codepoint or the list of values for
  each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, `:no` or the default `:yes`.

  * For a string, a list of atom values.

  ### Examples

      iex> Unicode.nfd_quick_check(?A)
      :yes

      iex> Unicode.nfd_quick_check(0x00C0)
      :no

  """
  @doc since: "2.1.0"
  @spec nfd_quick_check(codepoint_or_string) :: atom | [atom, ...]
  defdelegate nfd_quick_check(codepoint_or_string), to: Unicode.NfdQuickCheck

  @doc """
  Returns the `NFKC_Quick_Check` value of a codepoint or the list of values for
  each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, `:no`, `:maybe` or the default `:yes`.

  * For a string, a list of atom values.

  ### Examples

      iex> Unicode.nfkc_quick_check(?A)
      :yes

      iex> Unicode.nfkc_quick_check(0x0300)
      :maybe

  """
  @doc since: "2.1.0"
  @spec nfkc_quick_check(codepoint_or_string) :: atom | [atom, ...]
  defdelegate nfkc_quick_check(codepoint_or_string), to: Unicode.NfkcQuickCheck

  @doc """
  Returns the `NFKD_Quick_Check` value of a codepoint or the list of values for
  each codepoint in a string.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint or a `t:String.t/0`.

  ### Returns

  * For a codepoint, `:no` or the default `:yes`.

  * For a string, a list of atom values.

  ### Examples

      iex> Unicode.nfkd_quick_check(?A)
      :yes

      iex> Unicode.nfkd_quick_check(0x00C0)
      :no

  """
  @doc since: "2.1.0"
  @spec nfkd_quick_check(codepoint_or_string) :: atom | [atom, ...]
  defdelegate nfkd_quick_check(codepoint_or_string), to: Unicode.NfkdQuickCheck

  @doc """
  Returns the list of properties of each codepoint
  in a given string or the list of properties for a
  given codepoint.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * In the case of a single codepoint, an atom
    list of properties.

  * In the case of a string, one atom list for each
    codepoint in the `codepoint_or_string`.

  ### Examples

      iex> Unicode.properties 0x1bf0
      [
        :alphabetic,
        :case_ignorable,
        :grapheme_extend,
        :id_continue,
        :other_alphabetic,
        :xid_continue
      ]

      iex> Unicode.properties ?A
      [
        :alphabetic,
        :ascii_hex_digit,
        :cased,
        :changes_when_casefolded,
        :changes_when_casemapped,
        :changes_when_lowercased,
        :grapheme_base,
        :hex_digit,
        :id_continue,
        :id_start,
        :uppercase,
        :xid_continue,
        :xid_start
      ]

      iex> Unicode.properties ?+
      [:grapheme_base, :math, :pattern_syntax]

      iex> Unicode.properties "a1+"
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
        [
          :grapheme_base,
          :math,
          :pattern_syntax
        ]
      ]

  """
  @spec properties(codepoint_or_string) :: [atom, ...] | [[atom, ...], ...]
  defdelegate properties(codepoint_or_string), to: Unicode.Property

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters in the
  given string) adhere to the Derived Core Property `Alphabetic`
  otherwise returns `false`.

  These are all characters that are usually used as representations
  of letters/syllabes in words/sentences.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.alphabetic?(?a)
      true

      iex> Unicode.alphabetic?("A")
      true

      iex> Unicode.alphabetic?("Elixir")
      true

      iex> Unicode.alphabetic?("الإكسير")
      true

      # comma and whitespace
      iex> Unicode.alphabetic?("foo, bar")
      false

      iex> Unicode.alphabetic?("42")
      false

      iex> Unicode.alphabetic?("龍王")
      true

      # Summation, \u2211
      iex> Unicode.alphabetic?("∑")
      false

      # Greek capital letter sigma, \u03a3
      iex> Unicode.alphabetic?("Σ")
      true

  """
  @spec alphabetic?(codepoint_or_string) :: boolean
  defdelegate alphabetic?(codepoint_or_string), to: Unicode.Property

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) are either `alphabetic?/1` or
  `numeric?/1` otherwise returns `false`.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.alphanumeric? "1234"
      true

      iex> Unicode.alphanumeric? "KeyserSöze1995"
      true

      iex> Unicode.alphanumeric? "3段"
      true

      iex> Unicode.alphanumeric? "dragon@example.com"
      false

  """
  @spec alphanumeric?(codepoint_or_string) :: boolean
  defdelegate alphanumeric?(codepoint_or_string), to: Unicode.Property

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) adhere to Unicode category `:Nd`
  otherwise returns `false`.

  This group of characters represents the decimal digits zero
  through nine (0..9) and the equivalents in non-Latin scripts.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.digits?("123")
      true

      iex> Unicode.digits?("⅔")
      false

  """
  @spec digits?(codepoint_or_string) :: boolean
  defdelegate digits?(codepoint_or_string), to: Unicode.Property, as: :numeric?

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) adhere to Unicode categories `:Nd`,
  `:Nl` and `:No` otherwise returns `false`.

  This group of characters represents the decimal digits zero
  through nine (0..9), the equivalents in non-Latin scripts and
  other numeric characters such as fractions, superscripts and
  subscripts.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.numeric?("65535")
      true

      iex> Unicode.numeric?("42")
      true

      iex> Unicode.numeric?("lapis philosophorum")
      false

  """
  @spec numeric?(codepoint_or_string) :: boolean
  defdelegate numeric?(codepoint_or_string), to: Unicode.Property, as: :extended_numeric?

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) are `emoji` otherwise returns `false`.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.emoji? "🧐🤓🤩🤩️🤯"
      true

  """
  @spec emoji?(codepoint_or_string) :: boolean
  defdelegate emoji?(codepoint_or_string), to: Unicode.Emoji

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) the category `:Sm` otherwise returns `false`.

  These are all characters whose primary usage is in mathematical
  concepts (and not in alphabets). Notice that the numerical digits
  are not part of this group.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.math?(?=)
      true

      iex> Unicode.math?("=")
      true

      iex> Unicode.math?("1+1=2") # Digits do not have the `:math` property.
      false

      iex> Unicode.math?("परिस")
      false

      iex> Unicode.math?("∑") # Summation, \\u2211
      true

      iex> Unicode.math?("Σ") # Greek capital letter sigma, \\u03a3
      false

  """
  @spec math?(codepoint_or_string) :: boolean
  defdelegate math?(codepoint_or_string), to: Unicode.Property

  @doc """
  Returns either `true` if the codepoint has the `:cased` property
  or `false`.

  The `:cased` property means that this character has at least
  an upper and lower representation and possibly a titlecase
  representation too.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.cased? ?ယ
      false

      iex> Unicode.cased? ?A
      true

  """
  @spec cased?(codepoint_or_string) :: boolean
  defdelegate cased?(codepoint_or_string), to: Unicode.Property

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) are in the category `:Ll` otherwise returns `false`.

  Notice that there are many languages that do not have a distinction
  between cases. Their characters are not included in this group.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.lowercase?(?a)
      true

      iex> Unicode.lowercase?("A")
      false

      iex> Unicode.lowercase?("Elixir")
      false

      iex> Unicode.lowercase?("léon")
      true

      iex> Unicode.lowercase?("foo, bar")
      false

      iex> Unicode.lowercase?("42")
      false

      iex> Unicode.lowercase?("Σ")
      false

      iex> Unicode.lowercase?("σ")
      true

  """
  @spec lowercase?(codepoint_or_string) :: boolean
  defdelegate lowercase?(codepoint_or_string), to: Unicode.Property

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) are in the category `:Ll` otherwise returns `false`.

  This function is an alias for `lowercase?/1`.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.downcase?("léon")
      true

      iex> Unicode.downcase?("Elixir")
      false

  """
  defdelegate downcase?(codepoint_or_string), to: Unicode.Property, as: :lowercase?

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) are in the category `:Lu` otherwise returns `false`.

  Notice that there are many languages that do not have a distinction
  between cases. Their characters are not included in this group.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.uppercase?(?a)
      false

      iex> Unicode.uppercase?("A")
      true

      iex> Unicode.uppercase?("Elixir")
      false

      iex> Unicode.uppercase?("CAMEMBERT")
      true

      iex> Unicode.uppercase?("foo, bar")
      false

      iex> Unicode.uppercase?("42")
      false

      iex> Unicode.uppercase?("Σ")
      true

      iex> Unicode.uppercase?("σ")
      false

  """
  @spec uppercase?(codepoint_or_string) :: boolean
  defdelegate uppercase?(codepoint_or_string), to: Unicode.Property

  @doc """
  Returns `true` if a single Unicode codepoint (or all characters
  in the given string) are in the category `:Lu` otherwise returns `false`.

  This function is an alias for `uppercase?/1`.

  ### Arguments

  * `codepoint_or_string` is a single integer codepoint
    or a `t:String.t/0`.

  ### Returns

  * `true` or `false`.

  For the string-version, the result will be `true` only if _all_
  codepoints in the string adhere to the property.

  ### Examples

      iex> Unicode.upcase?("CAMEMBERT")
      true

      iex> Unicode.upcase?("Elixir")
      false

  """
  defdelegate upcase?(codepoint_or_string), to: Unicode.Property, as: :uppercase?

  @doc """
  Returns a list of tuples representing the
  assigned ranges of Unicode code points.

  This information is derived from the block
  ranges as defined by `Unicode.Block.blocks/0`.

  ### Returns

  * A list of 2-tuples representing the assigned ranges of Unicode code points.

  ### Examples

      iex> Unicode.assigned() |> hd()
      {0, 12255}

  """
  @spec assigned :: [{pos_integer, pos_integer}]
  defdelegate assigned, to: Unicode.Block, as: :assigned

  @deprecated "Use Unicode.assigned/0"
  def ranges do
    assigned()
  end

  @doc """
  Returns a list of tuples representing the
  full range of Unicode code points.

  ### Returns

  * A list with a single 2-tuple representing the full range of Unicode code points.

  ### Examples

      iex> Unicode.all()
      [{0, 1114111}]

  """
  @spec all :: [{0x0, 0x10FFFF}]
  def all do
    @all
  end

  @doc """
  Removes accents (diacritical marks) from
  a string.

  ### Arguments

  * `string` is any `t:String.t/0`.

  ### Returns

  * A string with all diacritical marks
    removed.

  ### Notes

  The string is first normalised to `:nfd` form
  and then all characters in the block
  `:combining_diacritical_marks` are removed
  from the string. Bytes that are not valid
  UTF-8 are returned unchanged.

  ### Examples

      iex> Unicode.unaccent("Et Ça sera sa moitié.")
      "Et Ca sera sa moitie."

  """
  def unaccent(string) do
    string
    |> String.normalize(:nfd)
    |> remove_diacritical_marks(<<>>)
  end

  defp remove_diacritical_marks(<<codepoint::utf8, rest::binary>>, acc) do
    if Unicode.Block.block(codepoint) == :combining_diacritical_marks do
      remove_diacritical_marks(rest, acc)
    else
      remove_diacritical_marks(rest, <<acc::binary, codepoint::utf8>>)
    end
  end

  # A byte that is not valid UTF-8 is kept as it is.
  defp remove_diacritical_marks(<<invalid_byte, rest::binary>>, acc) do
    remove_diacritical_marks(rest, <<acc::binary, invalid_byte>>)
  end

  defp remove_diacritical_marks(<<>>, acc) do
    acc
  end

  @doc """
  Returns the first index and grapheme count of each
  script detected in a string.

  ### Arguments

  * `string` is any `t:String.t/0`.

  ### Returns

  * A map where the key is a `t:script/0` and the value
    is a tuple where the first element is the index in the
    string where that script first appeared and the second
    element is the number of graphemes in that script.

  ### Notes

  Each grapheme is counted once. A grapheme whose codepoints
  belong to more than one script, such as a letter with a
  combining accent or an emoji with a variation selector,
  counts as the first script it holds other than `:common`
  and `:inherited`. A grapheme holding only those counts as
  `:common`, or as `:inherited` when that is its only script.

  A byte that is not valid UTF-8 has no script, so it is not
  counted, but it takes up one position in the index.

  ### Examples

      iex> Unicode.script_statistic "Tokyo is the capital of 日本"
      %{common: {5, 5}, han: {24, 2}, latin: {0, 19}}

      iex> Unicode.script_statistic "おはよう"
      %{hiragana: {0, 4}}

      iex> Unicode.script_statistic "Menu 🖥️ Café"
      %{common: {4, 3}, latin: {0, 8}}

  """
  @doc since: "1.16.0"

  @spec script_statistic(String.t()) :: %{script() => {non_neg_integer, pos_integer}}
  def script_statistic(string) when is_binary(string) do
    string
    |> String.graphemes()
    |> Enum.reduce({0, Map.new()}, fn grapheme, {index, map} ->
      {index + 1, count_script(map, grapheme_script(grapheme), index)}
    end)
    |> elem(1)
  end

  defp count_script(map, nil, _index) do
    map
  end

  defp count_script(map, script, index) do
    Map.update(map, script, {index, 1}, fn {first, count} -> {first, count + 1} end)
  end

  # A grapheme can hold codepoints of several scripts: a base
  # character with an `:inherited` combining mark or variation
  # selector, a `:common` dotted circle carrying a Devanagari
  # vowel sign, an Arabic prepended mark before a `:common`
  # digit. The grapheme counts as its first specific script,
  # then as `:common`, and as `:inherited` only when that is
  # all it holds. An invalid byte is a grapheme with no script.
  defp grapheme_script(grapheme) do
    scripts = Unicode.script(grapheme)

    case Enum.reject(scripts, &(&1 in [:common, :inherited])) do
      [script | _rest] -> script
      [] -> generic_script(scripts)
    end
  end

  defp generic_script([]) do
    nil
  end

  defp generic_script(scripts) do
    if :common in scripts do
      :common
    else
      :inherited
    end
  end

  @doc """
  Returns a keyword list of scripts in descending dominance
  order for a given string.

  Dominance is determined by (in order of priority):

  * Index of the first occurrence of the script.

  * Count of the number of graphemes in the script.

  * Lexical ordering of the script name (used as a final means
    to ensure returning a deterministic result).

  ### Arguments

  * `string` is any `t:String.t/0`.

  ### Returns

  * A keyword list where the key is a `t:script/0` and the value
    is a tuple where the first element is the index in the
    string where that script first appeared and the second
    element is the number of graphemes in that script. The list
    is ordered by descending dominance.

  ### Examples

      iex> Unicode.script_dominance "Tokyo is the capital of 日本"
      [latin: {0, 19}, common: {5, 5}, han: {24, 2}]

      iex> Unicode.script_dominance "おはよう"
      [hiragana: {0, 4}]

  """
  @doc since: "1.16.0"

  @spec script_dominance(String.t()) :: [{script(), {non_neg_integer, pos_integer}}]
  def script_dominance(string) do
    string
    |> script_statistic()
    |> Enum.sort(fn
      {script_1, {index_1, count_1}}, {script_2, {index_1, count_1}} ->
        to_string(script_1) < to_string(script_2)

      {_script_1, {index_1, count_1}}, {_script_2, {index_1, count_2}} ->
        count_1 < count_2

      {_script_1, {index_1, _count_1}}, {_script_2, {index_2, _count_2}} ->
        index_1 < index_2
    end)
  end

  @doc false
  def compact_ranges([{as, ae}, {bs, be} | rest]) when ae >= bs - 1 and as <= be do
    compact_ranges([{as, max(ae, be)} | rest])
  end

  def compact_ranges([{as, ae}, {_bs, be} | rest]) when ae >= be do
    compact_ranges([{as, ae} | rest])
  end

  def compact_ranges([first]) do
    [first]
  end

  def compact_ranges([first | rest]) do
    [first | compact_ranges(rest)]
  end
end

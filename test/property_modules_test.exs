defmodule Unicode.PropertyModules.Test do
  use ExUnit.Case, async: true

  # One entry per property module implementing Unicode.Property.Behaviour:
  # {module, lookup_function, codepoint, expected_value, default_codepoint, default_value}
  #
  # `codepoint` is a spot-check with a well-known property value;
  # `default_codepoint` is expected to take the module's default value.
  @property_modules [
    {Unicode.GeneralCategory, :category, ?A, :Lu, 0x10FFFF, :Cn},
    {Unicode.Script, :script, ?A, :latin, 0x10FFFF, :unknown},
    {Unicode.Block, :block, ?A, :basic_latin, 0x2FE0, :no_block},
    {Unicode.CanonicalCombiningClass, :combining_class, 0x0301, 230, ?A, 0},
    {Unicode.BidiClass, :bidi_class, 0x05D0, :r, ?A, :l},
    {Unicode.EastAsianWidth, :east_asian_width_category, 0xFF01, :f, ?A, :na},
    {Unicode.GraphemeClusterBreak, :grapheme_break, 0x200D, :zwj, ?A, :other},
    {Unicode.IndicConjunctBreak, :indic_conjunct_break, 0x094D, :linker, ?A, :none},
    {Unicode.IndicSyllabicCategory, :indic_syllabic_category, 0x094D, :virama, ?A, :other},
    {Unicode.JoiningType, :joining_type, 0x0628, :d, 0x0640, :c},
    {Unicode.LineBreak, :line_break, ?\n, :lf, ?A, :al},
    {Unicode.SentenceBreak, :sentence_break, ?A, :upper, ?\n, :lf},
    {Unicode.WordBreak, :word_break, ?A, :aletter, ?\n, :lf},
    {Unicode.Age, :age, ?A, :"1.1", 0x0378, :unassigned},
    {Unicode.NumericType, :numeric_type, ?1, :decimal, ?A, :none},
    {Unicode.DecompositionType, :decomposition_type, 0x00A0, :nobreak, ?A, :none},
    {Unicode.HangulSyllableType, :hangul_syllable_type, 0xAC00, :lv, ?A, :na},
    {Unicode.IndicPositionalCategory, :indic_positional_category, 0x0903, :right, ?A, :na},
    {Unicode.VerticalOrientation, :vertical_orientation, 0x3042, :u, ?A, :r},
    {Unicode.JoiningGroup, :joining_group, 0x0628, :beh, ?A, :no_joining_group},
    {Unicode.BidiPairedBracketType, :bidi_paired_bracket_type, ?(, :open, ?A, :none},
    {Unicode.NumericValue, :numeric_value, ?7, 7, ?A, nil},
    {Unicode.NfcQuickCheck, :nfc_quick_check, 0x0300, :maybe, ?A, :yes},
    {Unicode.NfdQuickCheck, :nfd_quick_check, 0x00C0, :no, ?A, :yes},
    {Unicode.NfkcQuickCheck, :nfkc_quick_check, 0x0300, :maybe, ?A, :yes},
    {Unicode.NfkdQuickCheck, :nfkd_quick_check, 0x00C0, :no, ?A, :yes}
  ]

  for {module, lookup_function, codepoint, expected, default_codepoint, default_value} <-
        @property_modules do
    describe "#{inspect(module)}" do
      test "codepoint lookup returns the expected value" do
        assert unquote(module).unquote(lookup_function)(unquote(codepoint)) ==
                 unquote(expected)
      end

      test "codepoint lookup returns the default value" do
        assert unquote(module).unquote(lookup_function)(unquote(default_codepoint)) ==
                 unquote(default_value)
      end

      test "string lookup returns a list including the expected value" do
        string = <<unquote(codepoint)::utf8>>

        assert unquote(expected) in unquote(module).unquote(lookup_function)(string)
      end

      test "string lookup skips bytes that are not valid UTF-8" do
        character = <<unquote(codepoint)::utf8>>
        lookup = &unquote(module).unquote(lookup_function)(&1)

        for invalid <- [<<0xFF>>, <<0xC3>>, <<0xE2, 0x82>>, <<0xED, 0xA0, 0x80>>] do
          assert lookup.(invalid) == []
          assert lookup.(invalid <> character) == lookup.(character)
          assert lookup.(character <> invalid) == lookup.(character)

          assert lookup.(character <> invalid <> character) ==
                   lookup.(character <> character)
        end
      end

      test "codepoint lookup raises on an out of range codepoint" do
        assert_raise FunctionClauseError, fn ->
          unquote(module).unquote(lookup_function)(0x110000)
        end
      end

      test "fetch/1 with a known value returns ranges" do
        assert {:ok, ranges} = unquote(module).fetch(unquote(expected))
        assert is_list(ranges)
        assert Enum.any?(ranges, fn {first, last} -> unquote(codepoint) in first..last end)
      end

      test "fetch/1 with an unknown value returns :error" do
        assert unquote(module).fetch("not a property value") == :error
      end

      test "get/1 returns ranges for a known value and nil otherwise" do
        assert is_list(unquote(module).get(unquote(expected)))
        assert unquote(module).get("not a property value") == nil
      end

      test "count/1 returns a positive integer" do
        assert unquote(module).count(unquote(expected)) > 0
      end

      test "aliases/0 returns a map" do
        assert is_map(unquote(module).aliases())
      end
    end
  end

  describe "fetch/1 alias resolution" do
    test "general category aliases resolve" do
      assert Unicode.GeneralCategory.fetch("uppercase letter") ==
               Unicode.GeneralCategory.fetch(:Lu)

      assert Unicode.GeneralCategory.fetch("Lu") == Unicode.GeneralCategory.fetch(:Lu)
    end

    test "script aliases resolve" do
      assert Unicode.Script.fetch("latn") == Unicode.Script.fetch(:latin)
    end

    test "the LC group category resolves and is exactly Lu, Ll and Lt" do
      # `LC` is the only General_Category group whose name is not a single letter, so it cannot come
      # from the first-letter grouping that derives `L`, `N`, `P` and the rest.
      assert {:ok, ranges} = Unicode.GeneralCategory.fetch(:Lc)
      assert Unicode.GeneralCategory.fetch("lc") == {:ok, ranges}
      assert Unicode.GeneralCategory.fetch("Cased_Letter") == {:ok, ranges}
      assert :Lc in Unicode.GeneralCategory.known_categories()

      assert Unicode.GeneralCategory.count(:Lc) ==
               Unicode.GeneralCategory.count(:Lu) + Unicode.GeneralCategory.count(:Ll) +
                 Unicode.GeneralCategory.count(:Lt)

      # A subset of `L`, which also includes the uncased `Lm` and `Lo`.
      assert Unicode.GeneralCategory.count(:Lc) < Unicode.GeneralCategory.count(:L)

      cased? = fn codepoint ->
        Enum.any?(ranges, fn {first, last} -> codepoint in first..last end)
      end

      assert cased?.(?A)
      assert cased?.(?a)
      assert cased?.(0x01C5)
      refute cased?.(0x02B0)
      refute cased?.(0x4E00)
    end

    test "adding LC does not change codepoint lookup" do
      # `category/1` must keep returning the base category, not the group.
      assert Unicode.GeneralCategory.category(?A) == :Lu
      assert Unicode.GeneralCategory.category(?a) == :Ll
    end

    test "a script named on a line with more than two aliases resolves by every spelling" do
      # `sc ; Copt ; Coptic ; Qaac` carries a short code, the canonical name and an ISO 15924 alias.
      # Building the alias map by inverting the many-to-one alias map collapsed these to a single
      # entry naming `:qaac`, which is not a script in the data, so the short code failed to resolve
      # and the canonical name was absent from the map altogether.
      assert Unicode.Script.fetch("copt") == Unicode.Script.fetch(:coptic)
      assert Unicode.Script.fetch("qaac") == Unicode.Script.fetch(:coptic)
      assert Unicode.Script.fetch("Coptic") == Unicode.Script.fetch(:coptic)
    end

    test "a block named on a line with more than two aliases resolves by every spelling" do
      assert Unicode.Block.fetch("latin1sup") == Unicode.Block.fetch(:latin_1_supplement)
      assert Unicode.Block.fetch("latin1") == Unicode.Block.fetch(:latin_1_supplement)
      assert Unicode.Block.fetch("Latin-1 Supplement") == Unicode.Block.fetch(:latin_1_supplement)

      assert Unicode.Block.fetch("cyrillicsupplementary") ==
               Unicode.Block.fetch(:cyrillic_supplement)
    end

    test "every alias Unicode publishes for a script or block resolves to that value" do
      # Derived from the data rather than a fixed list, so an alias added by a future Unicode
      # release is covered without editing this test.
      for {module, category, known} <- [
            {Unicode.Script, "sc", Unicode.Script.known_scripts()},
            {Unicode.Block, "blk", Unicode.Block.known_blocks()}
          ] do
        by_code =
          Unicode.Utils.property_value_alias()
          |> Map.fetch!(category)
          |> Enum.group_by(fn {_alias, code} -> code end, fn {alias, _code} -> alias end)

        for {code, aliases} <- by_code,
            spellings = [code | aliases],
            canonical = Enum.find(spellings, &(Unicode.Utils.maybe_atomize(&1) in known)),
            canonical != nil,
            spelling <- spellings do
          assert module.fetch(spelling) ==
                   module.fetch(Unicode.Utils.maybe_atomize(canonical)),
                 "#{inspect(module)} could not resolve #{inspect(spelling)} to #{canonical}"
        end
      end
    end

    test "block fetch resolves names with whitespace" do
      assert Unicode.Block.fetch("Basic Latin") == Unicode.Block.fetch(:basic_latin)
    end

    test "combining class fetches by integer" do
      assert {:ok, _ranges} = Unicode.CanonicalCombiningClass.fetch(230)
    end
  end

  describe "property server resolution" do
    test "the name property resolves to Unicode.CharacterName" do
      assert Unicode.fetch_property("name") == {:ok, Unicode.CharacterName}
      assert Unicode.fetch_property("na") == {:ok, Unicode.CharacterName}
    end

    test "newly added enumerated properties resolve to their modules" do
      assert Unicode.fetch_property("age") == {:ok, Unicode.Age}
      assert Unicode.fetch_property("nt") == {:ok, Unicode.NumericType}
      assert Unicode.fetch_property("nv") == {:ok, Unicode.NumericValue}
      assert Unicode.fetch_property("jg") == {:ok, Unicode.JoiningGroup}
      assert Unicode.fetch_property("dt") == {:ok, Unicode.DecompositionType}
      assert Unicode.fetch_property("hst") == {:ok, Unicode.HangulSyllableType}
      assert Unicode.fetch_property("bpt") == {:ok, Unicode.BidiPairedBracketType}
      assert Unicode.fetch_property("inpc") == {:ok, Unicode.IndicPositionalCategory}
      assert Unicode.fetch_property("vo") == {:ok, Unicode.VerticalOrientation}
      assert Unicode.fetch_property("nfc_qc") == {:ok, Unicode.NfcQuickCheck}
      assert Unicode.fetch_property("nfd_qc") == {:ok, Unicode.NfdQuickCheck}
      assert Unicode.fetch_property("nfkc_qc") == {:ok, Unicode.NfkcQuickCheck}
      assert Unicode.fetch_property("nfkd_qc") == {:ok, Unicode.NfkdQuickCheck}
      assert Unicode.fetch_property("scx") == {:ok, Unicode.ScriptExtensions}
      assert Unicode.fetch_property("script_extensions") == {:ok, Unicode.ScriptExtensions}
    end

    test "every enumerated property in the UCD has a backing module" do
      # `Unicode.Utils.property_servers/0` drops any property whose `Unicode.<CamelCasedProperty>`
      # module does not exist, so an unimplemented enumerated property is silently unresolvable.
      # Asserting the full set here means the next Unicode release that adds one fails a test
      # rather than requiring a manual diff of `PropertyAliases.txt` to notice.
      enumerated =
        Path.join(Unicode.data_dir(), "property_alias.txt")
        |> File.read!()
        |> String.split("# Enumerated Properties")
        |> Enum.at(1)
        |> String.split("# Binary Properties")
        |> Enum.at(0)
        |> String.split("\n")
        |> Enum.reject(&(String.starts_with?(&1, "#") or &1 == ""))
        |> Enum.map(&(String.split(&1, ";") |> hd() |> String.trim()))

      assert enumerated != []

      unresolvable =
        Enum.reject(enumerated, fn property ->
          match?({:ok, _module}, Unicode.fetch_property(String.downcase(property)))
        end)

      assert unresolvable == []
    end

    test "bidi_mirrored is a resolvable boolean property" do
      assert Unicode.Property.bidi_mirrored?(?\() == true
      assert Unicode.Property.bidi_mirrored?(?A) == false
      assert :bidi_mirrored in Unicode.Property.known_properties()
    end
  end

  describe "known values" do
    test "each property module returns its known values" do
      assert :Lu in Unicode.GeneralCategory.known_categories()
      assert :latin in Unicode.Script.known_scripts()
      assert :basic_latin in Unicode.Block.known_blocks()
      assert 230 in Unicode.CanonicalCombiningClass.known_combining_classes()
      assert :r in Unicode.BidiClass.known_bidi_classes()
      assert :f in Unicode.EastAsianWidth.known_east_asian_width_categories()
      assert :zwj in Unicode.GraphemeClusterBreak.known_grapheme_breaks()
      assert :linker in Unicode.IndicConjunctBreak.known_indic_conjunct_breaks()
      assert :virama in Unicode.IndicSyllabicCategory.known_indic_syllabic_categories()
      assert :d in Unicode.JoiningType.known_joining_types()
      assert :lf in Unicode.LineBreak.known_line_breaks()
      assert :upper in Unicode.SentenceBreak.known_sentence_breaks()
      assert :aletter in Unicode.WordBreak.known_word_breaks()
    end

    test "each property module returns its ranges map" do
      assert is_map(Unicode.GeneralCategory.categories())
      assert is_map(Unicode.Script.scripts())
      assert is_map(Unicode.Block.blocks())
      assert is_map(Unicode.CanonicalCombiningClass.combining_classes())
      assert is_map(Unicode.BidiClass.bidi_classes())
      assert is_map(Unicode.EastAsianWidth.east_asian_width_categories())
      assert is_map(Unicode.GraphemeClusterBreak.grapheme_breaks())
      assert is_map(Unicode.IndicConjunctBreak.indic_conjunct_break())
      assert is_map(Unicode.IndicSyllabicCategory.indic_syllabic_categories())
      assert is_map(Unicode.JoiningType.joining_types())
      assert is_map(Unicode.LineBreak.line_breaks())
      assert is_map(Unicode.SentenceBreak.sentence_breaks())
      assert is_map(Unicode.WordBreak.word_breaks())
    end
  end

  describe "derived categories" do
    test "derived categories include :Any, :Ascii and :Assigned" do
      derived = Unicode.GeneralCategory.Derived.categories()

      assert Map.has_key?(derived, :Any)
      assert Map.has_key?(derived, :Ascii)
      assert Map.has_key?(derived, :Assigned)
    end

    test "derived aliases are a map" do
      assert is_map(Unicode.GeneralCategory.Derived.aliases())
    end

    test "derived categories are resolvable through GeneralCategory" do
      assert {:ok, [{0, 127}]} = Unicode.GeneralCategory.fetch(:Ascii)
      assert {:ok, [{0, 0x10FFFF}]} = Unicode.GeneralCategory.fetch(:Any)
    end

    test "super categories combine their sub categories" do
      assert {:ok, letters} = Unicode.GeneralCategory.fetch(:L)
      assert Enum.any?(letters, fn {first, last} -> ?A in first..last end)
      assert Enum.any?(letters, fn {first, last} -> ?a in first..last end)
    end
  end

  describe "block assigned ranges" do
    test "assigned/0 returns compacted block ranges" do
      assigned = Unicode.Block.assigned()

      assert is_list(assigned)
      assert Enum.any?(assigned, fn {first, last} -> ?A in first..last end)
    end
  end
end

defmodule Unicode.Property.Test do
  use ExUnit.Case, async: true

  test "Emojis have all their properties" do
    assert Unicode.properties(128_721) ==
             [:emoji, :emoji_presentation, :extended_pictographic, :grapheme_base]

    assert Unicode.properties("🛑") ==
             [[:emoji, :emoji_presentation, :extended_pictographic, :grapheme_base]]
  end

  test "every property is false for a string that is not valid UTF-8" do
    for property <- Unicode.Property.known_properties(),
        # A codepoint that has the property, before, after and around the invalid bytes.
        [{codepoint, _last} | _rest] = Unicode.Property.get(property),
        codepoint not in 0xD800..0xDFFF,
        character = <<codepoint::utf8>>,
        invalid <- [<<0xFF>>, <<0xC3>>, <<0xED, 0xA0, 0x80>>],
        string <- [invalid, character <> invalid, invalid <> character] do
      assert apply(Unicode.Property, :"#{property}?", [string]) == false
      assert apply(Unicode.Property, property, [string]) == nil
    end
  end

  test "the numeric properties are false for a string that is not valid UTF-8" do
    for string <- [<<0xFF>>, <<"1", 0xC3>>, <<"1", 0xFF, "2">>] do
      refute Unicode.Property.numeric?(string)
      refute Unicode.Property.extended_numeric?(string)
      refute Unicode.Property.alphanumeric?(string)
    end
  end

  test "properties/1 skips bytes that are not valid UTF-8" do
    assert Unicode.properties(<<0xFF>>) == []
    assert Unicode.properties(<<"a", 0xFF, "1">>) == Unicode.properties("a1")
  end

  test "Indic_Conjunct_Break is not a binary property" do
    refute :incb in Unicode.Property.known_properties()
    refute function_exported?(Unicode.Property, :incb?, 1)

    assert Unicode.properties(0x094D) ==
             [
               :case_ignorable,
               :diacritic,
               :grapheme_extend,
               :grapheme_link,
               :id_continue,
               :xid_continue
             ]

    assert Unicode.IndicConjunctBreak.indic_conjunct_break(0x094D) == :linker
    assert Unicode.fetch_property("incb") == {:ok, Unicode.IndicConjunctBreak}
  end
end

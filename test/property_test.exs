defmodule Unicode.Property.Test do
  use ExUnit.Case, async: true

  test "Emojis have all their properties" do
    assert Unicode.properties(128_721) ==
             [:emoji, :emoji_presentation, :extended_pictographic, :grapheme_base]

    assert Unicode.properties("🛑") ==
             [[:emoji, :emoji_presentation, :extended_pictographic, :grapheme_base]]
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

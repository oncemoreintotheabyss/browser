import Style
import StyleOutput
import Testing

/// The computed `font-family`: a name that reads back as the same family when
/// written as identifiers is written so, and any other name is quoted.
struct FontFamilySerializationTests {
  private func serialized(_ families: [FontFamily]) -> String {
    var style = ComputedStyle()
    style.fontFamily = families
    return ComputedValueSerialization.value(of: .fontFamily, in: style)
  }

  @Test func namesOfIdentifiersAreNotQuoted() {
    #expect(
      serialized([.named("New Century Schoolbook"), .named("Verdana"), .generic(.serif)])
        == "New Century Schoolbook, Verdana, serif")
  }

  @Test func namesThatAreNotIdentifiersAreQuoted() {
    #expect(serialized([.named("21st Century")]) == "\"21st Century\"")
    #expect(serialized([.named("two  spaces")]) == "\"two  spaces\"")
    #expect(serialized([.named("")]) == "\"\"")
  }

  @Test func namesThatAreKeywordsAreQuoted() {
    #expect(serialized([.named("inherit"), .named("serif")]) == "\"inherit\", \"serif\"")
    #expect(serialized([.named("Default Font")]) == "\"Default Font\"")
  }

  @Test func quotesAndBackslashesInAQuotedNameAreEscaped() {
    #expect(serialized([.named("a\"b\\c d")]) == "\"a\\\"b\\\\c d\"")
  }
}

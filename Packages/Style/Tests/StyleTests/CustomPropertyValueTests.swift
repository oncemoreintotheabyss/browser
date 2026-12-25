import DOM
import Style
import Testing

/// `StyledDocument.customPropertyValue(_:of:)`, on `Documents/cascade.html`,
/// whose root sets `--accent`, `--gap`, and two custom properties that
/// refer to each other.
struct CustomPropertyValueTests {
  @Test
  func aCustomPropertyReadsAsItsTokensTrimmed() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/cascade.html")
    let root = try #require(styled.nodes.first { dom.localName(of: $0) == "html" })
    #expect(styled.customPropertyValue("--accent", of: root) == "green")
    #expect(styled.customPropertyValue("--gap", of: root) == "2px")
  }

  @Test
  func aCycleAndAnUnsetPropertyReadAsNothing() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/cascade.html")
    let root = try #require(styled.nodes.first { dom.localName(of: $0) == "html" })
    #expect(styled.customPropertyValue("--loop-a", of: root) == nil)
    #expect(styled.customPropertyValue("--missing", of: root) == nil)
  }

  @Test
  func anEmptyPropertyReadsAsASpaceAndDoubleDashIsNoProperty() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/variables.html")
    let custom = try #require(
      styled.nodes.first { dom.attribute(localName: "id", namespace: nil, of: $0) == "custom" })
    #expect(styled.customPropertyValue("--blank", of: custom) == " ")
    #expect(styled.customPropertyValue("--", of: custom) == nil)
  }

  @Test
  func anElementInheritsAndOverridesCustomProperties() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/cascade.html")
    let inherited = try #require(
      styled.nodes.first {
        dom.attribute(localName: "class", namespace: nil, of: $0) == "inherited"
      })
    #expect(styled.customPropertyValue("--accent", of: inherited) == "green")
    #expect(styled.customPropertyValue("--gap", of: inherited) == "9px")
  }
}

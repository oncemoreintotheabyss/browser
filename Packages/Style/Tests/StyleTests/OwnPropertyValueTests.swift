import DOM
import Style
import Testing

/// `StyledDocument.ownPropertyValue(_:of:)`: `color-scheme` and `content`, which
/// `ComputedStyle` does not carry, on `Documents/own-properties.html`.
struct OwnPropertyValueTests {
  private func value(_ name: String, ofID id: String) throws -> String? {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/own-properties.html")
    let element = try #require(
      styled.nodes.first { dom.attribute(localName: "id", namespace: nil, of: $0) == id })
    return styled.ownPropertyValue(name, of: element)
  }

  @Test func colorSchemeIsItsSchemesWithOnlyLastAndInherits() throws {
    #expect(try value("color-scheme", ofID: "quoted") == "dark light only")
    #expect(try value("color-scheme", ofID: "reset") == "normal")
  }

  @Test func contentIsItsListWithItsAlternativeText() throws {
    #expect(
      try value("content", ofID: "quoted")
        == #"open-quote "a\"b" attr(title) close-quote / "alt" "text""#)
  }

  @Test func aCounterLeavesOutTheDecimalStyle() throws {
    #expect(
      try value("content", ofID: "counted")
        == #"counter(item) counters(item, ".", upper-roman)"#)
  }

  @Test func pageIsItsNameAsWrittenOrAutoAndDoesNotInherit() throws {
    #expect(try value("page", ofID: "paged") == "Chapter")
    #expect(try value("page", ofID: "plain") == "auto")
  }

  @Test func pageInheritsOnlyWhenAskedTo() throws {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/own-properties.html")
    let paged = try #require(
      styled.nodes.first { dom.attribute(localName: "id", namespace: nil, of: $0) == "paged" })
    let children = dom.children(of: paged)
    let values = children.map { styled.ownPropertyValue("page", of: $0) }

    #expect(values == ["Chapter", "auto", "auto"])
  }

  @Test func contentIsNoneOrNormalAndOtherNamesHaveNoValue() throws {
    #expect(try value("content", ofID: "reset") == "none")
    #expect(try value("content", ofID: "plain") == "normal")
    #expect(try value("color", ofID: "plain") == nil)
  }
}

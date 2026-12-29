import DOM
import Style
import Testing

/// The computed values of Scroll-driven Animations 1's properties, which
/// `ComputedStyle` does not carry, from `StyledDocument.ownPropertyValue(_:of:)` on
/// `Documents/timelines.html`.
struct TimelineComputedValueTests {
  private func value(_ name: String, ofID id: String) throws -> String? {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/timelines.html")
    let element = try #require(
      styled.nodes.first { dom.attribute(localName: "id", namespace: nil, of: $0) == id })
    return styled.ownPropertyValue(name, of: element)
  }

  @Test func initialValues() throws {
    #expect(try value("scroll-timeline-name", ofID: "plain") == "none")
    #expect(try value("scroll-timeline-axis", ofID: "plain") == "block")
    #expect(try value("view-timeline-name", ofID: "plain") == "none")
    #expect(try value("view-timeline-axis", ofID: "plain") == "block")
    #expect(try value("view-timeline-inset", ofID: "plain") == "auto")
    #expect(try value("timeline-scope", ofID: "plain") == "none")
    #expect(try value("animation-range-start", ofID: "plain") == "normal")
    #expect(try value("animation-range-end", ofID: "plain") == "normal")
  }

  @Test func listsOfNamesAndAxes() throws {
    #expect(try value("scroll-timeline-name", ofID: "scroller") == "--a, --b")
    #expect(try value("scroll-timeline-axis", ofID: "scroller") == "x, block")
    #expect(try value("timeline-scope", ofID: "scroller") == "--a, --b")
    #expect(try value("view-timeline-name", ofID: "viewed") == "--v")
    #expect(try value("view-timeline-axis", ofID: "viewed") == "inline")
  }

  @Test func insetsAreAbsoluteAndOneWhenBothSidesMatch() throws {
    let inset = try value("view-timeline-inset", ofID: "viewed")
    #expect(inset == "10%, auto 5px")
  }

  @Test func rangesLeaveOutTheirDefaultOffsets() throws {
    let start = try value("animation-range-start", ofID: "scroller")
    let end = try value("animation-range-end", ofID: "scroller")
    #expect(start == "entry 20px")
    #expect(end == "exit")
    #expect(try value("animation-range-start", ofID: "viewed") == "cover")
    #expect(try value("animation-range-end", ofID: "viewed") == "50%")
  }

  @Test func noneInheritButInheritTakesTheParents() throws {
    #expect(try value("scroll-timeline-name", ofID: "child") == "none")
    #expect(try value("scroll-timeline-name", ofID: "inherited") == "--a, --b")
    #expect(try value("timeline-scope", ofID: "inherited") == "all")
  }
}

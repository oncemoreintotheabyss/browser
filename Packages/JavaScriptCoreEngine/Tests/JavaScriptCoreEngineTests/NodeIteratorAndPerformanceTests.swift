import Testing

@MainActor
@Suite struct NodeIteratorAndPerformanceTests {
  @Test func aNodeIteratorWalksTheSubtreeInTreeOrderThroughItsFilter() throws {
    let page = DocumentPage("bindings.html")
    try page.run("node-iterator.js")

    #expect(
      page.messages == [
        #"div p "One " b "two" #comment"#,
        #"#comment "two" b "One " p div"#,
        "div p b",
        "div p p false",
        "InvalidStateError",
        "function 4294967295 [object NodeIterator]",
      ]
    )
  }

  @Test func performanceNowCountsFromTheTimeOrigin() throws {
    let page = DocumentPage("bindings.html")
    try page.run("performance.js")

    #expect(page.messages == ["number true true true true [object Performance] true"])
  }
}

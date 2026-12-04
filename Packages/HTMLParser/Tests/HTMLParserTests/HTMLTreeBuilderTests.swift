import HTMLParser
import Testing

@Suite struct HTMLTreeBuilderTests {
  static func events(from builder: consuming HTMLTreeBuilder) -> [HTMLTreeEvent] {
    var builder = builder
    var events: [HTMLTreeEvent] = []
    while let event = builder.nextEvent() {
      events.append(event)
    }
    return events
  }

  static func node(_ rawValue: Int) -> HTMLNodeID {
    HTMLNodeID(rawValue: rawValue)
  }

  static func lastChild(of rawValue: Int) -> HTMLInsertionPoint {
    HTMLInsertionPoint(parent: node(rawValue))
  }

  @Test func buildsTheImpliedElementsAroundText() {
    let events = Self.events(from: HTMLTreeBuilder("<!DOCTYPE html>Hi"))

    let expected: [HTMLTreeEvent] = [
      .insertDocumentType(name: "html", publicIdentifier: "", systemIdentifier: ""),
      .createElement(Self.node(1), HTMLElementDescription(localName: "html")),
      .insert(Self.node(1), into: Self.lastChild(of: 0)),
      .createElement(Self.node(2), HTMLElementDescription(localName: "head")),
      .insert(Self.node(2), into: Self.lastChild(of: 1)),
      .closeElement(Self.node(2)),
      .createElement(Self.node(3), HTMLElementDescription(localName: "body")),
      .insert(Self.node(3), into: Self.lastChild(of: 1)),
      .insertText("Hi", into: Self.lastChild(of: 3)),
      .closeElement(Self.node(3)),
      .closeElement(Self.node(1)),
      .finish,
    ]
    #expect(events == expected)
  }

  @Test func returnsNilAfterFinish() {
    var builder = HTMLTreeBuilder("")
    while let event = builder.nextEvent(), event != .finish {}

    #expect(builder.nextEvent() == nil)
    #expect(builder.nextEvent() == nil)
  }

  @Test func saysWhereAStartTagBegins() {
    let events = Self.events(from: HTMLTreeBuilder("<html>\n  <body class=a>"))

    let body = HTMLElementDescription(
      localName: "body",
      attributes: [HTMLTreeAttribute(localName: "class", value: "a")],
      position: HTMLSourcePosition(line: 2, column: 3)
    )
    #expect(events.contains(.createElement(Self.node(3), body)))
    let html = HTMLElementDescription(
      localName: "html",
      position: HTMLSourcePosition(line: 1, column: 1)
    )
    #expect(events.contains(.createElement(Self.node(1), html)))
  }

  @Test func announcesQuirksModeBeforeTheFirstElement() {
    let events = Self.events(from: HTMLTreeBuilder("<p>"))

    #expect(events.first == .setDocumentMode(.quirks))
  }

  @Test func doesNotAnnounceNoQuirksMode() {
    let events = Self.events(from: HTMLTreeBuilder("<!DOCTYPE html>"))

    #expect(!events.contains(.setDocumentMode(.noQuirks)))
  }

  @Test func announcesLimitedQuirksMode() {
    let doctype = "<!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.0 Transitional//EN\" \"x\">"
    let events = Self.events(from: HTMLTreeBuilder(doctype))

    #expect(events.contains(.setDocumentMode(.limitedQuirks)))
  }

  @Test func addsTheAttributesOfARepeatedBodyTag() {
    let events = Self.events(from: HTMLTreeBuilder("<body a=1><body a=2 b=3>"))

    let added = [HTMLTreeAttribute(localName: "b", value: "3")]
    #expect(events.contains(.addAttributes(added, element: Self.node(3))))
  }

  @Test func stopsAtAScriptEndTagBeforeReadingOn() {
    var builder = HTMLTreeBuilder("<script>a</script><p>")
    var events: [HTMLTreeEvent] = []
    while let event = builder.nextEvent() {
      events.append(event)
      if case .runScript = event { break }
    }

    // html 1, head 2, script 3. Nothing after the end tag has been looked at yet.
    #expect(
      events.suffix(3) == [
        .insertText("a", into: Self.lastChild(of: 3)),
        .closeElement(Self.node(3)),
        .runScript(Self.node(3)),
      ])
    #expect(
      !events.contains { event in
        if case .createElement(_, let description) = event {
          description.localName == "p"
        } else {
          false
        }
      })
  }

  @Test func doesNotRunAScriptCutOffByTheEndOfTheInput() {
    let events = Self.events(from: HTMLTreeBuilder("<script>a"))

    #expect(!events.contains(.runScript(Self.node(3))))
  }

  @Test func parsesNoscriptAsTextOnlyWhenScriptingIsEnabled() throws {
    let markup = "<head><noscript><link></noscript>"
    let scriptingOff = try TreeRecorder.record(HTMLTreeBuilder(markup))
    let scriptingOn = try TreeRecorder.record(HTMLTreeBuilder(markup, isScriptingEnabled: true))

    #expect(HTML5LibTreeSerializer.serialize(scriptingOff.root).contains("|       <link>"))
    #expect(HTML5LibTreeSerializer.serialize(scriptingOn.root).contains("|       \"<link>\""))
  }

  @Test func reportsTreeConstructionAndTokenizerErrorsInOrder() {
    var builder = HTMLTreeBuilder("<!DOCTYPE html><p a a></x>")
    while builder.nextEvent() != nil {}

    let codes = builder.takeParseErrors().map(\.code)
    #expect(codes == ["duplicate-attribute", .treeConstruction])
    #expect(builder.takeParseErrors().isEmpty)
  }

  @Test func reportsATrailingSolidusOnANonVoidElement() {
    var builder = HTMLTreeBuilder("<!DOCTYPE html><div/></div>")
    while builder.nextEvent() != nil {}

    let expected = HTMLParseError(
      code: "non-void-html-element-start-tag-with-trailing-solidus",
      line: 1,
      column: 16
    )
    #expect(builder.takeParseErrors() == [expected])
  }

  @Test func namesTheOpenFormWhenCreatingAnElement() {
    let events = Self.events(from: HTMLTreeBuilder("<form><input></form><input>"))

    // html 1, head 2, body 3, form 4, input 5, input 6.
    let insideForm = HTMLElementDescription(
      localName: "input",
      position: HTMLSourcePosition(line: 1, column: 7),
      formOwner: Self.node(4)
    )
    let afterForm = HTMLElementDescription(
      localName: "input",
      position: HTMLSourcePosition(line: 1, column: 21)
    )
    #expect(events.contains(.createElement(Self.node(5), insideForm)))
    #expect(events.contains(.createElement(Self.node(6), afterForm)))
  }

  @Test func movesChildrenInTheAdoptionAgencyAlgorithm() {
    let events = Self.events(from: HTMLTreeBuilder("<b><p>x</b>y"))

    // html 1, head 2, body 3, b 4, p 5, and the b recreated inside the p is 6.
    let moved: [HTMLTreeEvent] = [
      .remove(Self.node(5)),
      .insert(Self.node(5), into: Self.lastChild(of: 3)),
      .createElement(Self.node(6), HTMLElementDescription(localName: "b")),
      .moveChildren(from: Self.node(5), into: Self.node(6)),
      .insert(Self.node(6), into: Self.lastChild(of: 5)),
      .closeElement(Self.node(4)),
    ]
    let start = events.firstIndex(of: .remove(Self.node(5))) ?? 0
    #expect(Array(events[start...].prefix(moved.count)) == moved)
  }

  @Test func ignoresALineFeedRightAfterPre() throws {
    let recorder = try TreeRecorder.record(HTMLTreeBuilder("<pre>\n\na</pre>"))

    #expect(HTML5LibTreeSerializer.serialize(recorder.root).contains("\"\na\""))
  }
}

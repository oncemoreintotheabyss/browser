import DOM
import DocumentParser
import Selectors
import Style
import StyleOutput
import Testing

/// The user action pseudo-classes and `:target`, from the elements the
/// embedder says are hovered, pressed, focused, and targeted:
/// `Tests/Fixtures/Interaction/states.html`. Each rule there gives a color
/// whose red channel names it.
struct InteractionStateTests {
  private struct Page {
    var dom: DOMTree
    var document: NodeID

    func element(_ id: String) throws -> NodeID {
      try #require(dom.descendants(of: document).first { dom.attribute("id", of: $0) == id })
    }

    func style(_ id: String, with interaction: InteractionState) throws -> ComputedStyle {
      let resolver = StyleResolver(
        stylesheets: [Stylesheet.userAgentHTML]
          + DocumentStylesheets.authorStylesheets(in: dom, document: document),
        environment: MediaEnvironment(width: 800, height: 600))
      let styled = resolver.style(
        dom, document: document, states: interaction.elementStates(in: dom))
      return try #require(styled.style(of: try element(id)))
    }
  }

  private func page() throws -> Page {
    var tree = DocumentTree()
    let document = tree.parseDocument(try Fixtures.text("Interaction/states.html"))
    return Page(dom: tree.dom, document: document)
  }

  private func red(_ color: AbsoluteColor) -> Int { Int((color.red * 255).rounded()) }

  private func red(_ color: StyleColor) -> Int {
    guard case .absolute(let absolute) = color else { return -1 }
    return red(absolute)
  }

  @Test func hoverAppliesToTheElementAndItsAncestors() throws {
    let page = try page()
    let hovered = InteractionState(hovered: try page.element("link"))
    #expect(red(try page.style("inner", with: hovered).color) == 2)
    #expect(red(try page.style("outer", with: hovered).color) == 1)
    #expect(red(try page.style("section", with: hovered).color) == 0)
  }

  @Test func activeAppliesToTheElementAndItsAncestors() throws {
    let page = try page()
    let pressed = InteractionState(active: try page.element("inner"))
    #expect(red(try page.style("outer", with: pressed).backgroundColor) == 3)
  }

  @Test func focusFocusWithinAndFocusVisible() throws {
    let page = try page()
    let link = try page.element("link")
    let byPointer = InteractionState(focused: link)
    let byKeyboard = InteractionState(focused: link, isFocusVisible: true)
    #expect(red(try page.style("link", with: byPointer).color) == 4)
    #expect(red(try page.style("outer", with: byPointer).borderTopColor) == 5)
    #expect(red(try page.style("link", with: byPointer).borderLeftColor) != 6)
    #expect(red(try page.style("link", with: byKeyboard).borderLeftColor) == 6)
  }

  @Test func targetAppliesToTheTargetOnly() throws {
    let page = try page()
    let targeted = InteractionState(target: try page.element("section"))
    #expect(red(try page.style("section", with: targeted).color) == 7)
    #expect(red(try page.style("outer", with: targeted).color) == 0)
  }

  @Test func aRuleSetSaysWhichStatesItsRulesUse() throws {
    let page = try page()
    let rules = RuleSet(
      stylesheets: DocumentStylesheets.authorStylesheets(in: page.dom, document: page.document),
      environment: MediaEnvironment(width: 800, height: 600))
    #expect(rules.usesState(.hover))
    #expect(rules.usesState(.target))
    #expect(!rules.usesState(.checked))
    let nested = RuleSet(
      stylesheets: [
        Stylesheet(
          parsing: "a:is(:not(:hover)) {} p::before:focus {} ::selection:active {}", origin: .author
        )
      ],
      environment: MediaEnvironment(width: 800, height: 600))
    #expect(nested.usesState(.hover))
    #expect(nested.usesState(.focus))
    // `::selection` is not styled here, so its states change nothing.
    #expect(!nested.usesState(.active))
    // The user-agent stylesheet has `:any-link:active` and nothing on hover.
    let userAgent = RuleSet(
      stylesheets: [.userAgentHTML], environment: MediaEnvironment(width: 800, height: 600))
    #expect(userAgent.usesState(.active))
    #expect(!userAgent.usesState(.hover))
  }
}

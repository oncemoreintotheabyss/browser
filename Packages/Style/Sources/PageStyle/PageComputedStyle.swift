import DOM
import DocumentParser
import ScriptEngineInterface
import Style
import StyleOutput
import Typesetting

/// `getComputedStyle()` for a page's scripts: the page's document styled whole, with the
/// user-agent stylesheet, its own `style` elements, and the stylesheets loaded for it, less the
/// inline styles `policy` blocks.
///
/// A script reads many values between two changes, so the last document styled is kept until
/// something its style comes from changes: its tree, `environment`, `policy`, or `stylesheets`.
///
/// Custom properties and Style's own properties (`StyledDocument.isOwnProperty(_:)`) are not in
/// `ComputedStyle`: they come from `StyledDocument`, and read as empty on a pseudo-element.
public final class PageComputedStyle: ComputedStyleReading {
  /// What the page's media queries and viewport units are answered from.
  public var environment: MediaEnvironment {
    didSet { if environment != oldValue { lastStyled = nil } }
  }

  /// Which inline styles apply; nil for all of them. Set it again whenever what it allows
  /// changes, which cannot be seen from here.
  public var policy: (any InlineStylePolicy)? {
    didSet { lastStyled = nil }
  }

  /// The document's linked and imported stylesheets loaded so far. Those that are not here are
  /// not applied.
  public var stylesheets = LoadedStylesheets() {
    didSet { lastStyled = nil }
  }

  private let textMeasurer: (any TextMeasuring)?
  private var lastStyled: (state: TreeState, styled: StyledDocument)?

  public init(
    environment: MediaEnvironment,
    policy: (any InlineStylePolicy)? = nil,
    textMeasurer: (any TextMeasuring)? = nil
  ) {
    self.environment = environment
    self.policy = policy
    self.textMeasurer = textMeasurer
  }

  public func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    let isOwnProperty = StyledDocument.isOwnProperty(property)
    if property.hasPrefix("--") || isOwnProperty {
      guard pseudoElement == nil else { return "" }
      let styled = styledDocument(of: element, in: tree.dom)
      let value =
        isOwnProperty
        ? styled.ownPropertyValue(property, of: element)
        : styled.customPropertyValue(property, of: element)
      return value ?? ""
    }
    let name = StyleProperty(rawValue: property)
    // Styling the page is slow: only for a property there is a value of.
    let isShorthand =
      ComputedValueSerialization.value(ofShorthand: property, in: .initial) != nil
    let isFlowRelative =
      ComputedValueSerialization.value(ofFlowRelative: property, in: .initial) != nil
    guard name != nil || isShorthand || isFlowRelative,
      let style = style(of: element, pseudoElement: pseudoElement, in: tree.dom)
    else { return "" }
    guard let name else {
      return ComputedValueSerialization.value(ofShorthand: property, in: style)
        ?? ComputedValueSerialization.value(ofFlowRelative: property, in: style) ?? ""
    }
    return ComputedValueSerialization.resolvedValue(of: name, in: style)
  }

  private func style(of element: NodeID, pseudoElement: String?, in dom: DOMTree)
    -> ComputedStyle?
  {
    let styled = styledDocument(of: element, in: dom)
    guard let node = styled.styledNode(for: element) else { return nil }
    guard let pseudoElement else { return styled.tree.style(of: node) }
    let name = pseudoElement.trimmingPrefix(while: { $0 == ":" })
    guard let generatedPseudoElement = StyleOutput.PseudoElement(rawValue: String(name)) else {
      return nil
    }
    let generated = styled.tree.children(of: node).first {
      styled.tree.origin(of: $0).pseudoElement == generatedPseudoElement
    }
    return generated.map { styled.tree.style(of: $0) }
  }

  /// The element's document styled as it is now.
  private func styledDocument(of element: NodeID, in dom: DOMTree) -> StyledDocument {
    let document = dom.nodeDocument(of: element)
    let state = TreeState(
      tree: dom.identity, mutationCount: dom.mutationCount, document: document)
    if let lastStyled, lastStyled.state == state { return lastStyled.styled }
    let author = DocumentStylesheets.authorStylesheets(
      in: dom, document: document, loaded: stylesheets, policy: policy)
    let styled = StyleResolver(
      stylesheets: [.userAgentHTML] + author, environment: environment, textMeasurer: textMeasurer
    ).style(dom, document: document, policy: policy)
    lastStyled = (state, styled)
    return styled
  }
}

/// A document as it was when it was styled. A page's frames have trees of their own, whose
/// counts and node IDs can be equal, so the tree is part of it.
private struct TreeState: Equatable {
  var tree: TreeIdentity
  var mutationCount: UInt64
  var document: NodeID
}

public import DOM
public import Selectors

/// What the user is doing to a document, as the embedder knows it: the
/// element under the pointer, the one being pressed, the focused one, and
/// the target of the URL's fragment. `elementStates(in:)` turns it into
/// the states the user action pseudo-classes and `:target` match.
///
/// https://html.spec.whatwg.org/multipage/semantics-other.html#pseudo-classes
public struct InteractionState: Sendable, Hashable {
  /// The element the pointer is over, the deepest one with a box.
  public var hovered: NodeID?
  /// The element being activated: pressed with the pointer's button.
  public var active: NodeID?
  /// The focused element.
  public var focused: NodeID?
  /// Whether the focus should be shown (`:focus-visible`): by the
  /// keyboard, not a click (Selectors 4, section 9.4, leaves the heuristic
  /// to the user agent).
  public var isFocusVisible: Bool
  /// The document's target element: the indicated part of the URL's
  /// fragment, when it is an element.
  public var target: NodeID?

  public init(
    hovered: NodeID? = nil,
    active: NodeID? = nil,
    focused: NodeID? = nil,
    isFocusVisible: Bool = false,
    target: NodeID? = nil
  ) {
    self.hovered = hovered
    self.active = active
    self.focused = focused
    self.isFocusVisible = isFocusVisible
    self.target = target
  }

  /// No interaction: nothing hovered, pressed, focused, or targeted.
  public static let none = Self()

  /// Each element's states, for `StyleResolver.style(_:document:states:)`:
  /// `:hover` and `:active` on the element and every ancestor element
  /// (HTML: an element "that has a descendant" matching them), `:focus` on
  /// the focused element, `:focus-within` on it and its ancestors,
  /// `:focus-visible` on it when the focus is visible, and `:target` on the
  /// target.
  public func elementStates(in tree: DOMTree) -> [NodeID: Set<ElementState>] {
    var states: [NodeID: Set<ElementState>] = [:]
    func add(_ state: ElementState, to node: NodeID?, ancestors: Bool) {
      var current = node
      while let element = current, tree.kind(of: element) == .element {
        states[element, default: []].insert(state)
        guard ancestors else { return }
        current = tree.parent(of: element)
      }
    }
    add(.hover, to: hovered, ancestors: true)
    add(.active, to: active, ancestors: true)
    add(.focus, to: focused, ancestors: false)
    add(.focusWithin, to: focused, ancestors: true)
    if isFocusVisible { add(.focusVisible, to: focused, ancestors: false) }
    add(.target, to: target, ancestors: false)
    return states
  }
}

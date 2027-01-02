import DOM

/// What stays the same of a window when a navigation replaces its document and its realm: its
/// place among the page's windows, and the target name by which `window.open()` and a `target`
/// attribute find it. The page, each iframe, and each window `open()` opened have one.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#navigables
@MainActor
final class Navigable {
  /// The navigable holding the iframe this one belongs to; nil for a top-level one.
  private(set) weak var parent: Navigable?

  /// The navigable whose document opened this one; nil for an iframe's, the page's, and one
  /// opened with `noopener`.
  private(set) weak var opener: Navigable?

  /// The windows that can find each other by name.
  let group: NavigableGroup

  /// The bindings of the window that holds its document now.
  weak var bindings: DOMBindings?

  private var name = ""

  /// The origin of the document the name was given to.
  private var namedOrigin: DocumentOrigin?

  /// A top-level navigable in `group`, opened by `opener` if there is one.
  init(group: NavigableGroup = NavigableGroup(), opener: Navigable? = nil) {
    self.group = group
    self.opener = opener
    group.add(self)
  }

  /// The navigable of an iframe in `parent`'s document, named `name`, the iframe's `name`
  /// attribute as it gets its window: changing the attribute later does not rename it.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#create-a-new-child-navigable
  init(parent: Navigable?, name: String) {
    self.parent = parent
    self.name = name
    group = parent?.group ?? NavigableGroup()
  }

  /// The name that finds it, which `window.name` reads and sets; empty for none.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#navigable-target-names
  var targetName: String {
    get {
      forgetNameOfAnotherOrigin()
      return name
    }
    set {
      name = newValue
      namedOrigin = origin
    }
  }

  /// Clears the name of a top-level navigable without an opener once its document has another
  /// origin than the one the name was given to, so that no site reads another's.
  ///
  /// https://html.spec.whatwg.org/multipage/browsing-the-web.html#finalize-a-cross-document-navigation
  func forgetNameOfAnotherOrigin() {
    guard parent == nil, opener == nil, let origin, let namedOrigin, origin != namedOrigin
    else { return }
    name = ""
    self.namedOrigin = nil
  }

  /// The origin of its document, once it has one.
  private var origin: DocumentOrigin? {
    guard let host = bindings?.host, let document = host.document else { return nil }
    return host.tree.dom.origin(of: document)
  }

  /// The top-level navigable it is in, or itself.
  private var topLevel: Navigable { parent?.topLevel ?? self }

  /// It and the navigables of its document's iframes, and of theirs, in tree order.
  private var inclusiveDescendants: [Navigable] {
    [self] + (bindings?.childWindows.navigables ?? []).flatMap(\.inclusiveDescendants)
  }
}

extension Navigable {
  /// Whether `target` is a keyword for a window that is always there.
  static func isKeywordForExisting(_ target: String) -> Bool {
    ["", "_self", "_parent", "_top"].contains(target.lowercased())
  }

  /// The navigable `target` chooses from this one's document, or nil for a new window: for
  /// `_blank`, or a name no window has.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#the-rules-for-choosing-a-navigable
  func choose(_ target: String) -> Navigable? {
    switch target.lowercased() {
    case "", "_self": self
    case "_blank": nil
    case "_parent": parent ?? self
    case "_top": topLevel
    default: find(target)
    }
  }

  /// The navigable named `name`: in this one's document, then in its page, then in another
  /// top-level window of the group, the latest opened first, when this one is familiar with it.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#find-a-navigable-by-target-name
  private func find(_ name: String) -> Navigable? {
    let inPage = inclusiveDescendants + topLevel.inclusiveDescendants
    if let found = inPage.first(where: { $0.targetName == name }) { return found }
    return group.topLevel.filter { $0 !== topLevel }.flatMap(\.inclusiveDescendants)
      .first { $0.targetName == name && isFamiliar(with: $0) }
  }

  /// https://html.spec.whatwg.org/multipage/document-sequences.html#familiar-with
  private func isFamiliar(with other: Navigable) -> Bool {
    if isSameOrigin(as: other) || topLevel === other { return true }
    if let opener = other.opener, isFamiliar(with: opener) { return true }
    return sequence(first: other, next: \.parent).dropFirst().contains { isSameOrigin(as: $0) }
  }

  private func isSameOrigin(as other: Navigable) -> Bool {
    guard let origin, let otherOrigin = other.origin else { return false }
    return origin == otherOrigin
  }
}

/// The top-level windows that opened each other, which can find each other by name. A window
/// opened with `noopener` starts a group of its own.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#browsing-context-group
@MainActor
final class NavigableGroup {
  private struct Member {
    weak var navigable: Navigable?
  }

  private var members: [Member] = []

  /// The group's open windows, the latest opened first.
  var topLevel: [Navigable] { members.reversed().compactMap(\.navigable) }

  fileprivate func add(_ navigable: Navigable) {
    members.removeAll { $0.navigable == nil }
    members.append(Member(navigable: navigable))
  }
}

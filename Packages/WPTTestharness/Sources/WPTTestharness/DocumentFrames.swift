import ScriptEngineInterface

/// The iframes of one document of a page's run, and the windows it opens: their documents load
/// with the whole run's (`PageFrames`), their navigations checked against this document's
/// policies, and with this document's policies when they have no response of their own.
@MainActor
final class DocumentFrames: FrameLoading {
  private let frames: PageFrames
  private let policies: (any DocumentPolicies)?
  private let policedFetches: PolicedFetches?

  /// The document's host, which has this as its frames.
  private weak var host: DocumentHost?

  init(
    frames: PageFrames, policies: (any DocumentPolicies)? = nil,
    policedFetches: PolicedFetches? = nil, host: DocumentHost? = nil
  ) {
    self.frames = frames
    self.policies = policies
    self.policedFetches = policedFetches
    self.host = host
  }

  func loadFrame(_ source: FrameSource, navigation: FrameNavigation) {
    frames.load(
      source, navigation: navigation, policies: policies(of: source),
      policedFetches: policedFetches)
  }

  /// How the document `source` names gets its policies: a clone of this document's, made now,
  /// when no response of its own will deliver any, or else from its response's headers.
  ///
  /// The spec clones those of the document that navigates, which is another one when a script
  /// or a hyperlink elsewhere navigates the frame: this stands for it.
  private func policies(of source: FrameSource) -> PageFrames.PoliciesOfResponse {
    guard let policies else { return { _ in nil } }
    guard source.inheritsPolicies else { return { policies.delivered(by: $0) } }
    guard let host, let document = host.document else { return { _ in policies } }
    let inherited = policies.inherited(from: document, in: host.tree.dom)
    return { _ in inherited }
  }
}

extension FrameSource {
  /// Whether the document has no response to deliver its policies, and so inherits them: a
  /// srcdoc one, or one whose URL's scheme is a local one.
  ///
  /// https://fetch.spec.whatwg.org/#local-scheme
  var inheritsPolicies: Bool {
    switch self {
    case .srcdoc: true
    case .url(let url): ["about", "blob", "data"].contains(url.prefix { $0 != ":" }.lowercased())
    }
  }
}

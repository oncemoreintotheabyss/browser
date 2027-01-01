import DOM
import ScriptEngineInterface

/// Native functions behind the resources a `link` element links to: `Bindings/LinkedResources.js`
/// decides when a link fetches, from which URL, and as what, and the page's
/// ``ResourceFetching`` fetches it. The bindings tell it when a script connects a `link` or
/// changes one's attributes.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#fetching-and-processing-a-resource-from-a-link-element
extension DOMBindings {
  func installLinkedResourceFunctions() {
    // `fetchLinkedResource(fields, answer)`: `fields` is the URL, mode, credentials mode,
    // referrer policy, integrity, destination, and initiator. `answer` gets whether a response
    // came, rather than a network error, and whether it is a stylesheet's success. False, and
    // no request, when the page has no Fetch.
    define("fetchLinkedResource") { [unowned self] arguments in
      let fields = arguments.strings(0)
      guard let fetcher = self.host.fetcher, arguments.values.count > 1, fields.count > 6 else {
        return .boolean(false)
      }
      let answer = arguments.values[1]
      var request = self.potentialCORSRequest(fields, destination: fields[5])
      request.initiator = fields[6]
      fetcher.fetch(request) { [weak self] response in
        guard let self else { return }
        self.callFromHost(answer, withArguments: [response != nil, self.isStyleSheet(response)])
      }
      return .boolean(true)
    }
  }

  /// Whether `response` is a stylesheet's success: not a network error, an ok status (or an
  /// opaque response, whose status the page cannot see), and, when its headers can be read, a
  /// `Content-Type` of `text/css`. Without the page's MIME type parser, the type is not checked.
  ///
  /// https://html.spec.whatwg.org/multipage/links.html#link-type-stylesheet:process-the-linked-resource
  private func isStyleSheet(_ response: ResourceResponse?) -> Bool {
    guard let response else { return false }
    if response.type == "opaque" { return true }
    guard (200...299).contains(response.status) else { return false }
    guard let mimeTypes = host.mimeTypes else { return true }
    // "Extract a MIME type" reads the header list's values combined.
    let contentTypes = response.headers.filter { $0.name.lowercased() == "content-type" }
    guard !contentTypes.isEmpty else { return false }
    let combined = contentTypes.map(\.value).joined(separator: ", ")
    return mimeTypes.extract(fromContentType: combined)?.essence == "text/css"
  }

  /// Called when a script first meets a `link` element: from here on, mutations look for the
  /// links they connect. The links already in the document are the parser's, which the page
  /// does not fetch.
  func noteLinkElement() {
    guard !mayHaveInsertedLinks else { return }
    mayHaveInsertedLinks = true
    markParserInsertedLinksConnected()
  }

  /// Counts the links in the document as already connected. Called before each script runs,
  /// so that the parser's are never taken for ones a script connected.
  func markParserInsertedLinksConnected() {
    guard mayHaveInsertedLinks, let document = host.document else { return }
    connectedLinks = Set(linkElements(in: document))
  }

  /// Hands the link bindings each `link` element that became connected since the last
  /// mutation, in tree order. Every mutation that can connect an element calls this.
  func updateLinks() {
    guard mayHaveInsertedLinks, let document = host.document else { return }
    let links = linkElements(in: document)
    let newlyConnected = links.filter { !connectedLinks.contains($0) }
    connectedLinks = Set(links)
    for element in newlyConnected {
      shared.invokeMethod("linkConnected", withArguments: [handle(for: element)])
    }
  }

  /// Tells the link bindings that an attribute of `element` was set, changed, or removed, when
  /// `element` is a `link`.
  func linkAttributeChanged(_ name: String, of element: NodeID) {
    let dom = host.tree.dom
    guard dom.namespaceURI(of: element) == .htmlNamespace, dom.localName(of: element) == "link"
    else { return }
    shared.invokeMethod("linkAttributeChanged", withArguments: [handle(for: element), name])
  }

  private func linkElements(in document: NodeID) -> [NodeID] {
    host.tree.dom.elements(withLocalName: "link", namespace: .htmlNamespace, in: document)
  }
}

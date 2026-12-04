/// What the tree builder remembers about an element it asked the consumer to create: enough
/// to answer the questions tree construction asks of the stack of open elements and the list
/// of active formatting elements, and to create the element again from the same token.
struct OpenElement: Sendable {
  var id: HTMLNodeID
  var namespace: HTMLNamespace
  var localName: String

  /// The attributes of the token the element was created for.
  var attributes: [HTMLTreeAttribute]

  /// The node the element was last inserted into. Kept up to date only while the element is
  /// on the stack of open elements, which is the only time it is read.
  var parent: HTMLNodeID?

  /// The template contents, when this is an HTML `template` element.
  var templateContents: HTMLNodeID?

  func isHTML(_ name: String) -> Bool {
    namespace == .html && localName == name
  }

  func isHTML(oneOf names: Set<String>) -> Bool {
    namespace == .html && names.contains(localName)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#special
  var isSpecial: Bool {
    switch namespace {
    case .html: ElementNames.special.contains(localName)
    case .mathML: ElementNames.mathMLSpecial.contains(localName)
    case .svg: ElementNames.svgSpecial.contains(localName)
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#mathml-text-integration-point
  var isMathMLTextIntegrationPoint: Bool {
    namespace == .mathML && ElementNames.mathMLTextIntegrationPoints.contains(localName)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#html-integration-point
  var isHTMLIntegrationPoint: Bool {
    switch namespace {
    case .html: return false
    case .svg: return ElementNames.svgSpecial.contains(localName)
    case .mathML:
      guard localName == "annotation-xml" else { return false }
      let encoding = attributes.first { $0.namespace == nil && $0.localName == "encoding" }
      let value = encoding?.value.lowercasedASCII
      return value == "text/html" || value == "application/xhtml+xml"
    }
  }
}

extension String {
  /// The string with ASCII upper alphas lowercased and every other code point left alone.
  var lowercasedASCII: String {
    var result = String.UnicodeScalarView()
    for scalar in unicodeScalars {
      result.append(scalar.asciiLowercased)
    }
    return String(result)
  }
}

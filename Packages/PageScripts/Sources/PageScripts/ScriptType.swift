import DOM

/// What a `script` element holds, from its `type` and `language` attributes: step 8 onwards
/// of "prepare the script element".
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
public enum ScriptType: Equatable, Sendable {
  case classic
  case dataBlock
  case importMap
  case module

  /// The type of an HTML `script` element.
  public init(of script: NodeID, in dom: DOMTree) {
    let type = dom.attribute("type", of: script)
    let language = dom.attribute("language", of: script)
    let typeString: String
    if type == "" || (type == nil && (language == nil || language == "")) {
      typeString = "text/javascript"
    } else if let type {
      typeString = type.trimmingASCIIWhitespace()
    } else {
      typeString = "text/" + (language ?? "")
    }
    let lowercased = typeString.lowercased()
    if JavaScriptMIMEType.essences.contains(lowercased) {
      self = .classic
    } else if lowercased == "module" {
      self = .module
    } else if lowercased == "importmap" {
      self = .importMap
    } else {
      self = .dataBlock
    }
  }
}

extension String {
  /// Without leading and trailing ASCII whitespace: tab, line feed, form feed, carriage
  /// return, and space.
  ///
  /// https://infra.spec.whatwg.org/#strip-leading-and-trailing-ascii-whitespace
  func trimmingASCIIWhitespace() -> String {
    let whitespace: Set<Character> = ["\t", "\n", "\u{0C}", "\r", " "]
    let start = firstIndex { !whitespace.contains($0) } ?? endIndex
    let end = lastIndex { !whitespace.contains($0) }.map(index(after:)) ?? start
    return String(self[start..<max(start, end)])
  }
}

import DOM
import DocumentParser

extension TestPage {
  /// `outerHTML` of an HTML element: its start tag, what `innerHTML` gives,
  /// and its end tag. Enough for the pages that name subtests after their
  /// elements; namespaced attributes and void elements are not written
  /// specially.
  func outerHTML(of element: NodeID) -> String {
    let name = tree.localName(of: element) ?? ""
    var startTag = "<" + name
    for attribute in tree.attributes(of: element) {
      startTag += " \(attribute.localName)=\"\(Self.escapedAttributeValue(attribute.value))\""
    }
    return startTag + ">" + documentTree.serializeHTMLFragment(of: element) + "</\(name)>"
  }

  /// An attribute value escaped as the HTML fragment serialization
  /// algorithm escapes it.
  private static func escapedAttributeValue(_ value: String) -> String {
    var result = ""
    for scalar in value.unicodeScalars {
      switch scalar {
      case "&": result += "&amp;"
      case "\"": result += "&quot;"
      case "<": result += "&lt;"
      case ">": result += "&gt;"
      case "\u{A0}": result += "&nbsp;"
      default: result.unicodeScalars.append(scalar)
      }
    }
    return result
  }
}

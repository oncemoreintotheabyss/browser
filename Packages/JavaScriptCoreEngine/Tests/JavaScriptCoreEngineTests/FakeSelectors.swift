import DOM
import DocumentParser
import Foundation
import ScriptEngineInterface

/// A stand-in for the page's selectors engine, enough to test the bindings: a list of
/// compound selectors made of a type or `*`, an `#id`, and `.class`es, without combinators.
/// Anything else is a syntax error.
struct FakeSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    var compounds: [FakeCompoundSelector] = []
    for item in text.split(separator: ",") {
      compounds.append(try FakeCompoundSelector(parsing: item.trimmingCharacters(in: .whitespaces)))
    }
    guard !compounds.isEmpty else { throw .syntax }
    return FakeSelectorList(compounds: compounds)
  }
}

private struct FakeSelectorList: ElementSelector {
  let compounds: [FakeCompoundSelector]

  func matches(_ element: NodeID, scopingRoot: NodeID, in tree: DOMTree) -> Bool {
    compounds.contains { $0.matches(element, in: tree) }
  }
}

private struct FakeCompoundSelector {
  var type: String?
  var id: String?
  var classes: [String] = []

  init(parsing text: String) throws(DOMError) {
    let nameCharacters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_")
    var parts: [(marker: Character?, name: String)] = []
    for character in text {
      if character == "#" || character == "." {
        parts.append((character, ""))
      } else if nameCharacters.contains(character) || character == "*" {
        if parts.isEmpty { parts.append((nil, "")) }
        parts[parts.count - 1].name.append(character)
      } else {
        throw .syntax
      }
    }
    guard !parts.isEmpty, parts.allSatisfy({ !$0.name.isEmpty }) else { throw .syntax }
    for part in parts {
      switch part.marker {
      case "#": id = part.name
      case ".": classes.append(part.name)
      default: type = part.name
      }
    }
  }

  func matches(_ element: NodeID, in tree: DOMTree) -> Bool {
    if let type, type != "*", tree.localName(of: element) != type { return false }
    if let id, tree.id(of: element) != id { return false }
    return classes.allSatisfy { tree.classNames(of: element).contains($0) }
  }
}

/// A stand-in for the page's style engine: an element's computed value of a property is
/// its `data-` attribute of that name, or empty.
struct AttributeComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    tree.dom.attribute("data-\(property)", of: element) ?? ""
  }
}

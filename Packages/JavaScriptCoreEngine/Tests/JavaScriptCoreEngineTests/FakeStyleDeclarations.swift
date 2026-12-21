import Foundation
import ScriptEngineInterface

/// A stand-in for the page's style engine, enough to test `element.style`: the longhands
/// `color`, `float`, `background-color`, and `margin-top`, `-right`, `-bottom`, and
/// `-left`, the shorthand `margin` (one value for all four sides), and custom properties.
/// A value is any text but `invalid`; serialization keeps each longhand, never a shorthand.
struct FakeStyleDeclarations: StyleDeclarationParsing {
  private static let sides = ["margin-top", "margin-right", "margin-bottom", "margin-left"]
  private static let supported = Set(["color", "float", "background-color"] + sides)

  func declarations(in text: String) -> [StyleDeclaration] {
    var result: [StyleDeclaration] = []
    for item in text.split(separator: ";") {
      let parts = item.split(separator: ":", maxSplits: 1)
      guard parts.count == 2 else { continue }
      var value = parts[1].trimmingCharacters(in: .whitespaces)
      let isImportant = value.hasSuffix("!important")
      if isImportant {
        value = value.dropLast("!important".count).trimmingCharacters(in: .whitespaces)
      }
      let property = parts[0].trimmingCharacters(in: .whitespaces)
      guard let parsed = declarations(setting: property, to: value) else { continue }
      for var declaration in parsed {
        declaration.isImportant = isImportant
        result.removeAll { $0.property == declaration.property }
        result.append(declaration)
      }
    }
    return result
  }

  func declarations(setting property: String, to value: String) -> [StyleDeclaration]? {
    let longhands = longhands(of: property)
    guard !longhands.isEmpty, !value.isEmpty, value != "invalid" else { return nil }
    return longhands.map { StyleDeclaration(property: $0, value: value) }
  }

  func longhands(of property: String) -> [String] {
    if property.hasPrefix("--") || Self.supported.contains(property) { return [property] }
    return property == "margin" ? Self.sides : []
  }

  func value(of property: String, in declarations: [StyleDeclaration]) -> String {
    let values = longhands(of: property).map { longhand in
      declarations.first { $0.property == longhand }?.value
    }
    guard let first = values.first, let value = first, values.allSatisfy({ $0 == value }) else {
      return ""
    }
    return value
  }

  func serialize(_ declarations: [StyleDeclaration]) -> String {
    declarations.map { declaration in
      let priority = declaration.isImportant ? " !important" : ""
      return "\(declaration.property): \(declaration.value)\(priority);"
    }
    .joined(separator: " ")
  }

  func supports(property: String, value: String) -> Bool {
    declarations(setting: property, to: value) != nil
  }

  /// Only `(property: value)`.
  func supports(condition: String) -> Bool {
    guard condition.hasPrefix("("), condition.hasSuffix(")") else { return false }
    let declaration = declarations(in: String(condition.dropFirst().dropLast()))
    return declaration.count == 1
  }
}

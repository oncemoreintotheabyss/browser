import ScriptEngineInterface

/// Style declarations where `color` is the only property, any value parses, and every block
/// serializes as `fixed`: enough to show that the page's parser reaches its realm.
struct FixedStyleDeclarations: StyleDeclarationParsing {
  func declarations(in text: String) -> [StyleDeclaration] { [] }

  func declarations(setting property: String, to value: String) -> [StyleDeclaration]? {
    property == "color" ? [StyleDeclaration(property: property, value: value)] : nil
  }

  func longhands(of property: String) -> [String] { property == "color" ? [property] : [] }

  func value(of property: String, in declarations: [StyleDeclaration]) -> String { "" }

  func serialize(_ declarations: [StyleDeclaration]) -> String { "fixed" }

  func supports(property: String, value: String) -> Bool { property == "color" }

  func supports(condition: String) -> Bool { false }
}

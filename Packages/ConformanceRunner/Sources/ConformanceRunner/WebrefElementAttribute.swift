import Foundation

/// A content attribute a spec defines: a definition of type `element-attr` in webref's `dfns/`.
public struct WebrefElementAttribute: Equatable, Sendable {
  public var name: String
  /// What the definition is for: the elements it belongs to, or a set the spec names, such as
  /// HTML's `global` and `htmlsvg-global`. Empty when the spec gives neither.
  public var elements: [String]
  /// The shortname of the spec that defines it.
  public var spec: String

  public init(name: String, elements: [String], spec: String) {
    self.name = name
    self.elements = elements
    self.spec = spec
  }
}

extension Webref {
  /// The content attributes a spec defines, sorted by name, or none when webref has no
  /// definitions of the spec.
  public func elementAttributes(inSpec spec: String) throws -> [WebrefElementAttribute] {
    let file = extracts.appending(path: "dfns/\(spec).json")
    guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
      return []
    }
    return try decode(DefinitionsExtract.self, from: file).dfns
      .filter { $0.type == "element-attr" }
      .compactMap { definition in
        definition.linkingText.first.map { name in
          WebrefElementAttribute(name: name, elements: definition.for, spec: spec)
        }
      }
      .sorted { $0.name < $1.name }
  }
}

private struct DefinitionsExtract: Decodable {
  struct Definition: Decodable {
    var linkingText: [String]
    var type: String
    var `for`: [String]
  }

  var dfns: [Definition]
}

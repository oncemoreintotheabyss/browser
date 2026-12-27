import Foundation

/// A CSS property webref lists, and the spec that defines it.
public struct WebrefCSSProperty: Equatable, Sendable {
  public var name: String
  /// The shortname of the spec that defines it, such as `css-text` or `css-backgrounds-4`.
  public var spec: String

  public init(name: String, spec: String) {
    self.name = name
    self.spec = spec
  }
}

extension Webref {
  /// Every CSS property, by name: `ed/css.json` lists each once, linking where it is defined,
  /// and the spec is the one in `ed/css/` whose URL that link starts with.
  public func cssProperties() throws -> [WebrefCSSProperty] {
    let specURLs = try specs(in: "css").map { spec, file in
      (spec, try decode(CSSExtract.self, from: file).spec.url)
    }
    let index = try decode(CSSIndex.self, from: extracts.appending(path: "css.json"))
    return index.properties.compactMap { property in
      specURLs.first { property.href.hasPrefix($0.1) }.map { spec, _ in
        WebrefCSSProperty(name: property.name, spec: spec)
      }
    }
    .sorted { $0.name < $1.name }
  }
}

private struct CSSIndex: Decodable {
  struct Property: Decodable {
    var name: String
    var href: String
  }

  var properties: [Property]
}

private struct CSSExtract: Decodable {
  struct Spec: Decodable {
    var url: String
  }

  var spec: Spec
}

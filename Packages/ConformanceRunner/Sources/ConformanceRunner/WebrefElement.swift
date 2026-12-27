import Foundation

/// An element webref lists, from the spec that defines it, with its DOM interface.
public struct WebrefElement: Equatable, Sendable {
  public var name: String
  /// The shortname of the spec that defines it, such as `html`, `SVG2`, or `mathml-core`.
  public var spec: String
  /// Its interface, such as `HTMLAnchorElement`, when the spec gives one.
  public var interface: String?

  public init(name: String, spec: String, interface: String?) {
    self.name = name
    self.spec = spec
    self.interface = interface
  }
}

extension Webref {
  /// Every element of every spec in `ed/elements/`, sorted by name, then spec.
  public func elements() throws -> [WebrefElement] {
    try specs(in: "elements")
      .flatMap { spec, file in
        try decode(ElementsExtract.self, from: file).elements.map { element in
          WebrefElement(name: element.name, spec: spec, interface: element.interface)
        }
      }
      .sorted { ($0.name, $0.spec) < ($1.name, $1.spec) }
  }
}

private struct ElementsExtract: Decodable {
  struct Element: Decodable {
    var name: String
    var interface: String?
  }

  var elements: [Element]
}

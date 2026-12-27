/// One feature an upstream list says exists, such as a CSS property, and the spec module that
/// defines it, whose gap list names it when it is not implemented.
public struct CoverageFeature: Equatable, Sendable {
  /// The feature, as the package and its gap list name it.
  public var id: String
  /// The spec module, which names the gap list: `<module>.txt`.
  public var module: String

  public init(id: String, module: String) {
    self.id = id
    self.module = module
  }
}

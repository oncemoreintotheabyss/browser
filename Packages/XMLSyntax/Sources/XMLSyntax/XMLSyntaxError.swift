/// The error that stopped parsing, and where it was found. Every error is fatal: XML 1.0
/// forbids a processor to carry on as normal after a well-formedness error.
public struct XMLSyntaxError: Error, Equatable, Sendable, CustomStringConvertible {
  public var code: XMLSyntaxErrorCode
  public var position: XMLSourcePosition

  public init(code: XMLSyntaxErrorCode, position: XMLSourcePosition) {
    self.code = code
    self.position = position
  }

  public var description: String {
    "\(code.rawValue) at \(position.line):\(position.column)"
  }
}

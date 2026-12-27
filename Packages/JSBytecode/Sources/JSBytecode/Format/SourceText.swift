/// A function's [[SourceText]]: the source text its declaration,
/// expression, method, arrow function, or class matched, which
/// Function.prototype.toString returns.
///
/// It is a range of the code units of the whole source the function was
/// compiled from, which every code block compiled from that source shares
/// rather than copying. Two source texts are equal when their text is.
///
/// ECMA-262 section 20.2.3.5: <https://tc39.es/ecma262/#sec-function.prototype.tostring>
public struct SourceText: Hashable, Sendable {
  /// The UTF-16 code units of the whole source.
  public let source: [UInt16]
  /// The function's text, as a range of `source`.
  public let range: Range<Int>

  public init(source: [UInt16], range: Range<Int>) {
    self.source = source
    self.range = range
  }

  /// The function's text.
  public var codeUnits: ArraySlice<UInt16> { source[range] }

  public static func == (left: Self, right: Self) -> Bool {
    left.codeUnits == right.codeUnits
  }

  public func hash(into hasher: inout Hasher) {
    hasher.combine(codeUnits)
  }
}

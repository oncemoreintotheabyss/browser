/// What the JSON text parser makes values with, so that a caller can build its own values
/// straight from the text: `InfraValue`s here, a JavaScript engine's heap values in
/// `JSON.parse`. A builder may be noncopyable, so an engine's runtime can be one.
///
/// The parser calls the builder in source order: a list's elements and a map's members are
/// each made before they are added, and a list or map is ended after its last one.
///
/// https://tc39.es/ecma262/#sec-json.parse
public protocol JSONValueBuilder: ~Copyable {
  /// A value the builder makes.
  associatedtype Value

  /// A list being built, from `beginList()` to `endList(_:)`.
  associatedtype ListBuilder

  /// A map being built, from `beginMap()` to `endMap(_:)`.
  associatedtype MapBuilder

  /// `true` or `false`, from the code units at `source`.
  mutating func makeBoolean(_ boolean: Bool, source: Range<Int>) -> Value

  /// `null`, from the code units at `source`.
  mutating func makeNull(source: Range<Int>) -> Value

  /// A number, from the code units at `source`.
  mutating func makeNumber(_ number: Double, source: Range<Int>) -> Value

  /// A string, its escapes decoded into code units, lone surrogates kept, from the code units
  /// at `source`, quotes included.
  mutating func makeString(_ units: [UInt16], source: Range<Int>) -> Value

  mutating func beginList() -> ListBuilder

  mutating func append(_ element: Value, to list: inout ListBuilder)

  /// The finished list, or a failure the parser reports where the list ends.
  mutating func endList(_ list: ListBuilder) throws(JSONBuildFailure) -> Value

  mutating func beginMap() -> MapBuilder

  /// Adds a member, in source order; a key may come again.
  mutating func set(_ key: [UInt16], to value: Value, in map: inout MapBuilder)

  mutating func endMap(_ map: MapBuilder) -> Value
}

/// Why a builder could not make a value, which the parser reports as a `JSONTextFailure`.
public struct JSONBuildFailure: Error {
  public let message: String

  public init(message: String) {
    self.message = message
  }
}

/// Why a text is not JSON, and the code unit offset where the parser found out.
public struct JSONTextFailure: Error, Equatable, CustomStringConvertible {
  public let message: String
  public let position: Int

  public init(message: String, position: Int) {
    self.message = message
    self.position = position
  }

  /// The message and where: `Unexpected token at position 3`.
  public var description: String { "\(message) at position \(position)" }
}

extension JSONValueBuilder where Self: ~Copyable {
  /// The value of `units` as JSON text, made with this builder, or a failure where
  /// `JSON.parse` would throw a SyntaxError. Lists and maps nested deeper than
  /// `maximumDepth` fail rather than overflow the stack: the parser recurses.
  ///
  /// https://tc39.es/ecma262/#sec-json.parse
  public mutating func parseJSONText(
    _ units: some Collection<UInt16>,
    maximumDepth: Int
  ) throws(JSONTextFailure) -> Value {
    var parser = JSONTextParser(Array(units), maximumDepth: maximumDepth)
    return try parser.parseText(&self)
  }
}

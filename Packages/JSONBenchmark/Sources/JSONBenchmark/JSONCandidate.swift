/// One JSON parser and serializer under measurement. It is given a document's text once, then
/// parses it and serializes what it parsed, as many times as the benchmark asks.
public protocol JSONCandidate: AnyObject {
  /// The name the report shows.
  var name: String { get }

  /// Takes the document's text in the form the parser reads (a string, bytes, or a value in its
  /// engine), outside the timed work.
  func prepare(_ text: String) throws

  /// Parses the prepared text, keeping the result for `serialize()`.
  func parse() throws

  /// Serializes the last parse's result, returning the JSON text it wrote.
  func serialize() throws -> String
}

/// A candidate that could not do its work.
public struct CandidateFailure: Error, CustomStringConvertible {
  public var description: String

  public init(_ description: String) {
    self.description = description
  }
}

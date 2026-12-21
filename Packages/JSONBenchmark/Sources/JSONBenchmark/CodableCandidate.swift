import Foundation

/// Foundation's `JSONDecoder` and `JSONEncoder`, through `AnyJSON`, since the documents have no
/// schema here.
public final class CodableCandidate: JSONCandidate {
  public let name = "Foundation JSONDecoder"
  private var bytes = Data()
  private var value: AnyJSON?

  public init() {}

  public func prepare(_ text: String) {
    bytes = Data(text.utf8)
  }

  public func parse() throws {
    value = try JSONDecoder().decode(AnyJSON.self, from: bytes)
  }

  public func serialize() throws -> String {
    guard let value else { throw CandidateFailure("nothing parsed") }
    return String(decoding: try JSONEncoder().encode(value), as: UTF8.self)
  }
}

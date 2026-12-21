import Foundation

/// Foundation's `JSONSerialization`, which reads and writes bytes into Foundation objects.
public final class JSONSerializationCandidate: JSONCandidate {
  public let name = "Foundation JSONSerialization"
  private var bytes = Data()
  private var value: Any?

  public init() {}

  public func prepare(_ text: String) {
    bytes = Data(text.utf8)
  }

  public func parse() throws {
    value = try JSONSerialization.jsonObject(with: bytes, options: [.fragmentsAllowed])
  }

  public func serialize() throws -> String {
    guard let value else { throw CandidateFailure("nothing parsed") }
    let written = try JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed])
    return String(decoding: written, as: UTF8.self)
  }
}

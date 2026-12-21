import Infra
import JSNumerics

/// Infra's "parse a JSON string to an Infra value" and "serialize an Infra value to a JSON
/// string", with JSNumerics' Number::toString for numbers.
public final class InfraCandidate: JSONCandidate {
  public let name = "Infra"
  private var text = ""
  private var value: InfraValue?

  public init() {}

  public func prepare(_ text: String) {
    self.text = text
  }

  public func parse() throws {
    guard let parsed = InfraValue.parseJSONString(text) else {
      throw CandidateFailure("Infra could not parse the text")
    }
    value = parsed
  }

  public func serialize() throws -> String {
    guard let value else { throw CandidateFailure("nothing parsed") }
    return value.serializeToJSONString { numberToString($0) }
  }
}

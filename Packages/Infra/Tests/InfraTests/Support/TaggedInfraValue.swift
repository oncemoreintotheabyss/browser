import Foundation
import Testing

@testable import Infra

/// An Infra value written in a fixture as a tagged JSON array, so that a map's order and a
/// number's exact value survive Foundation's JSON reader: `["boolean", true]`, `["list", [...]]`,
/// `["map", [[key, value], ...]]`, `["null"]`, `["number", 1.5]` or `["number", "-0"]` (a
/// string for what JSON cannot write), and `["string", "..."]`.
enum TaggedInfraValue {
  static func value(_ tagged: Any) throws -> InfraValue {
    let array = try #require(tagged as? [Any])
    let tag = try #require(array.first as? String)
    switch tag {
    case "boolean": return .boolean(try #require(array[1] as? Bool))
    case "list": return .list(try #require(array[1] as? [Any]).map { try value($0) })
    case "map": return .orderedMap(try orderedMap(array[1]))
    case "null": return .null
    case "number": return .number(try number(array[1]))
    case "string": return .string(try #require(array[1] as? String))
    default: throw TaggedValueError(tag: tag)
    }
  }

  private static func orderedMap(_ entries: Any) throws -> InfraValue.OrderedMap {
    var map = InfraValue.OrderedMap()
    for entry in try #require(entries as? [[Any]]) {
      map[try #require(entry[0] as? String)] = try value(entry[1])
    }
    return map
  }

  private static func number(_ number: Any) throws -> Double {
    if let text = number as? String { return try #require(Double(text)) }
    return try #require(number as? Double)
  }
}

/// A tag no Infra value has.
struct TaggedValueError: Error {
  let tag: String
}

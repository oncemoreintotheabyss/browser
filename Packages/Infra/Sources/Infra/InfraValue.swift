/// A value JSON can hold, as Infra's JSON algorithms give and take it: a string, a number, a
/// boolean, null, a list, or an ordered map.
///
/// Strings compare by code point, as Infra's "is" does, not by Swift's canonical equivalence.
///
/// https://infra.spec.whatwg.org/#json
public enum InfraValue: Equatable, Sendable {
  case boolean(Bool)
  case list([InfraValue])
  case null
  case number(Double)
  case orderedMap(OrderedMap)
  case string(String)

  public static func == (left: InfraValue, right: InfraValue) -> Bool {
    switch (left, right) {
    case (.boolean(let leftBoolean), .boolean(let rightBoolean)): leftBoolean == rightBoolean
    case (.list(let leftList), .list(let rightList)): leftList == rightList
    case (.null, .null): true
    case (.number(let leftNumber), .number(let rightNumber)): leftNumber == rightNumber
    case (.orderedMap(let leftMap), .orderedMap(let rightMap)): leftMap == rightMap
    case (.string(let leftString), .string(let rightString)):
      leftString.isIdentical(to: rightString)
    default: false
    }
  }
}

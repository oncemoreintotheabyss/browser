/// One piece of a formatted list, as Intl.ListFormat's `formatToParts`
/// gives it: an item of the list, or the text between items.
public struct ListFormatPart: Hashable, Sendable {
  public let type: ListFormatPartType
  public let value: String

  public init(type: ListFormatPartType, value: String) {
    self.type = type
    self.value = value
  }
}

/// The kinds of piece a formatted list has, each raw value the `type`
/// `formatToParts` writes.
public enum ListFormatPartType: String, Hashable, Sendable {
  case element
  case literal
}

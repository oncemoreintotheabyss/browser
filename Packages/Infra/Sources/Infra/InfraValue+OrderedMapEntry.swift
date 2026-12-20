extension InfraValue.OrderedMap {
  /// One key of an ordered map and its value.
  public struct Entry: Equatable, Sendable {
    public var key: String
    public var value: InfraValue

    public init(key: String, value: InfraValue) {
      self.key = key
      self.value = value
    }

    public static func == (left: Entry, right: Entry) -> Bool {
      left.key.isIdentical(to: right.key) && left.value == right.value
    }
  }
}

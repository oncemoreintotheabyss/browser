extension InfraValue {
  /// Infra's ordered map from strings to values: its entries stay in the order they were first
  /// set, and keys match by code point, as Infra's "is" does.
  ///
  /// https://infra.spec.whatwg.org/#ordered-map
  public struct OrderedMap: Equatable, Sendable, ExpressibleByDictionaryLiteral {
    /// The entries, in order.
    public private(set) var entries: [Entry] = []

    public init() {}

    /// A map of `elements` in order, a later duplicate key replacing the earlier one's value.
    public init(dictionaryLiteral elements: (String, InfraValue)...) {
      for (key, value) in elements { self[key] = value }
    }

    /// The keys, in order.
    public var keys: [String] { entries.map(\.key) }

    public var count: Int { entries.count }

    public var isEmpty: Bool { entries.isEmpty }

    /// The value for `key`, or nil when the map has none. Setting a key the map has replaces
    /// its value in place ("set"); setting a new one appends it; setting nil removes it.
    public subscript(key: String) -> InfraValue? {
      get { entries.first { $0.key.isIdentical(to: key) }?.value }
      set {
        let index = entries.firstIndex { $0.key.isIdentical(to: key) }
        switch (index, newValue) {
        case (let index?, let value?): entries[index].value = value
        case (let index?, nil): entries.remove(at: index)
        case (nil, let value?): entries.append(Entry(key: key, value: value))
        case (nil, nil): break
        }
      }
    }

    /// A map of `entries` as they are, which must have no duplicate keys.
    init(uniqueEntries entries: [Entry]) {
      self.entries = entries
    }
  }
}

/// The list behind the URL Standard's `URLSearchParams` interface, with its
/// operations, as a value. JavaScript bindings wrap it; a URL's query object
/// keeps one in step with the URL's query.
///
/// Names and values are compared code point by code point, as the standard
/// does, not by Swift's `==`, which treats canonically equivalent strings
/// (`é` and `e` with a combining acute) as equal.
///
/// https://url.spec.whatwg.org/#interface-urlsearchparams
///
///     var params = URLSearchParams("?q=swift&page=2")
///     params.set(name: "page", value: "3")
///     params.append(name: "lang", value: "en")
///     params.serialized  // "q=swift&page=3&lang=en"
public struct URLSearchParams: Sendable {
  /// One name-value pair of the list.
  public struct Pair: Sendable {
    public var name: String
    public var value: String

    public init(name: String, value: String) {
      self.name = name
      self.value = value
    }

    /// Whether this pair is named `name`, and has `value` when one is given.
    func matches(name: String, value: String? = nil) -> Bool {
      guard self.name.unicodeScalars.elementsEqual(name.unicodeScalars) else { return false }
      guard let value else { return true }
      return self.value.unicodeScalars.elementsEqual(value.unicodeScalars)
    }
  }

  /// The pairs, in order. Names may repeat.
  public private(set) var list: [Pair]

  /// An empty list.
  public init() {
    list = []
  }

  /// The pairs, in order: the constructor given a sequence of pairs.
  public init(_ list: [Pair]) {
    self.list = list
  }

  /// `query` parsed as `application/x-www-form-urlencoded`, after removing
  /// one leading `?`: the constructor given a string.
  public init(_ query: String) {
    let scalars = query.unicodeScalars
    let unprefixed = scalars.first == "?" ? String(scalars.dropFirst()) : query
    list = URLEncodedParser.parse(Array(unprefixed.utf8))
  }

  /// `bytes` parsed as `application/x-www-form-urlencoded`, with no `?`
  /// removed: a body's `formData()`. Bytes that are not UTF-8 survive
  /// until percent-decoding is done, so `%`-escapes can complete them.
  public init(urlEncoded bytes: [UInt8]) {
    list = URLEncodedParser.parse(bytes)
  }
  /// The number of pairs.
  public var size: Int { list.count }

  /// The list serialized as `application/x-www-form-urlencoded`: the
  /// interface's stringifier.
  public var serialized: String {
    URLEncodedSerializer.serialize(list.map { ($0.name, $0.value) })
  }

  /// Adds a pair at the end.
  public mutating func append(name: String, value: String) {
    list.append(Pair(name: name, value: value))
  }

  /// Removes every pair named `name`, or only those that also have `value`.
  public mutating func delete(name: String, value: String? = nil) {
    list.removeAll { $0.matches(name: name, value: value) }
  }

  /// The value of the first pair named `name`.
  public func get(_ name: String) -> String? {
    list.first { $0.matches(name: name) }?.value
  }

  /// The values of every pair named `name`, in order.
  public func getAll(_ name: String) -> [String] {
    list.filter { $0.matches(name: name) }.map(\.value)
  }

  /// Whether a pair is named `name`, and has `value` when one is given.
  public func has(name: String, value: String? = nil) -> Bool {
    list.contains { $0.matches(name: name, value: value) }
  }

  /// Gives the first pair named `name` the value `value` and removes the
  /// others with that name, or appends the pair when there is none.
  public mutating func set(name: String, value: String) {
    guard let first = list.firstIndex(where: { $0.matches(name: name) }) else {
      append(name: name, value: value)
      return
    }
    list[first].value = value
    let rest = list.index(after: first)
    list[rest...].removeAll { $0.matches(name: name) }
  }

  /// Sorts the pairs by name, comparing UTF-16 code units, keeping the
  /// order of pairs with the same name.
  public mutating func sort() {
    list = list.enumerated()
      .sorted { left, right in
        let leftName = left.element.name.utf16
        let rightName = right.element.name.utf16
        if leftName.elementsEqual(rightName) { return left.offset < right.offset }
        return leftName.lexicographicallyPrecedes(rightName)
      }
      .map(\.element)
  }
}

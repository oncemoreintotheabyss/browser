/// A header list: headers in order, names possibly repeated, matched byte-case-insensitively.
///
/// https://fetch.spec.whatwg.org/#concept-header-list
public struct HeaderList: Sendable, Hashable, Sequence, ExpressibleByArrayLiteral {
  public private(set) var headers: [Header]

  public init(_ headers: [Header] = []) {
    self.headers = headers
  }

  public init(arrayLiteral elements: (String, String)...) {
    self.init(elements.map { Header(name: $0.0, value: $0.1) })
  }

  public func makeIterator() -> IndexingIterator<[Header]> {
    headers.makeIterator()
  }

  public var isEmpty: Bool { headers.isEmpty }

  /// Whether a header's name is a byte-case-insensitive match for `name`.
  ///
  /// https://fetch.spec.whatwg.org/#header-list-contains
  public func contains(_ name: String) -> Bool {
    headers.contains { HTTPByte.caseInsensitiveEquals($0.name, name) }
  }

  /// "Get": the values of every header named `name`, in order, separated by `, `; `nil` when
  /// there is none.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-get
  public func get(_ name: String) -> String? {
    let values = headers.filter { HTTPByte.caseInsensitiveEquals($0.name, name) }.map(\.value)
    return values.isEmpty ? nil : values.joined(separator: ", ")
  }

  /// "Get, decode, and split": the values of `name` split at commas outside quoted strings.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-get-decode-split
  public func getDecodeAndSplit(_ name: String) -> [String]? {
    get(name).map(HeaderValueSplitter.split)
  }

  /// "Append": a name already in the list keeps the casing of its first header.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-append
  public mutating func append(_ header: Header) {
    var header = header
    if let first = headers.first(where: { HTTPByte.caseInsensitiveEquals($0.name, header.name) }) {
      header.name = first.name
    }
    headers.append(header)
  }

  public mutating func append(name: String, value: String) {
    append(Header(name: name, value: value))
  }

  /// "Delete": remove every header named `name`.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-delete
  public mutating func delete(_ name: String) {
    headers.removeAll { HTTPByte.caseInsensitiveEquals($0.name, name) }
  }

  /// "Set": the first header named `name` takes `value` and the others go; or append.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-set
  public mutating func set(name: String, value: String) {
    guard let index = headers.firstIndex(where: { HTTPByte.caseInsensitiveEquals($0.name, name) })
    else {
      append(name: name, value: value)
      return
    }
    headers[index].value = value
    headers = headers.enumerated()
      .filter { offset, header in
        offset == index || !HTTPByte.caseInsensitiveEquals(header.name, name)
      }
      .map(\.element)
  }

  /// "Combine": the first header named `name` gets `, ` and `value` added; or append.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-combine
  public mutating func combine(name: String, value: String) {
    guard let index = headers.firstIndex(where: { HTTPByte.caseInsensitiveEquals($0.name, name) })
    else {
      append(name: name, value: value)
      return
    }
    headers[index].value += ", " + value
  }

  /// "Sort and combine": one header per lowercased name, sorted by bytes, values combined;
  /// `set-cookie` headers stay separate.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-sort-and-combine
  public func sortedAndCombined() -> HeaderList {
    // "Byte less than": compare the code points, which stand for bytes.
    let names = Set(headers.map { HTTPByte.lowercased($0.name) })
      .sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
    var combined = HeaderList()
    for name in names {
      if name == "set-cookie" {
        for header in headers where HTTPByte.caseInsensitiveEquals(header.name, name) {
          combined.headers.append(Header(name: name, value: header.value))
        }
      } else if let value = get(name) {
        combined.headers.append(Header(name: name, value: value))
      }
    }
    return combined
  }
}

import Foundation

/// Structured Field Values for HTTP, RFC 9651: the data types of section 3, parsed by section 4.2
/// and serialized by section 4.1.
///
/// https://www.rfc-editor.org/rfc/rfc9651.html
public enum StructuredField {
  /// A bare item (section 3.3).
  public enum BareItem: Sendable, Hashable {
    /// Section 3.3.1: at most 15 digits.
    case integer(Int64)
    /// Section 3.3.2: at most 12 integer digits and 3 fractional digits, exactly.
    case decimal(Decimal)
    /// Section 3.3.3: printable ASCII.
    case string(String)
    /// Section 3.3.4.
    case token(String)
    /// Section 3.3.5.
    case byteSequence([UInt8])
    /// Section 3.3.6.
    case boolean(Bool)
    /// Section 3.3.7: seconds since the Unix epoch.
    case date(Int64)
    /// Section 3.3.8: Unicode text.
    case displayString(String)
  }

  /// One parameter: a key and its value (section 3.1.2).
  public struct Parameter: Sendable, Hashable {
    public var key: String
    public var value: BareItem

    public init(key: String, value: BareItem) {
      self.key = key
      self.value = value
    }
  }

  /// Parameters, an ordered map of keys to bare items (section 3.1.2).
  public struct Parameters: Sendable, Hashable {
    public var members: [Parameter]

    public init(_ members: [Parameter] = []) {
      self.members = members
    }

    /// The value of the parameter named `key`.
    public subscript(key: String) -> BareItem? {
      members.first { $0.key == key }?.value
    }

    /// Sets a parameter, overwriting an existing one in place, as parsing does (4.2.3.2 step 7).
    mutating func set(_ key: String, to value: BareItem) {
      if let index = members.firstIndex(where: { $0.key == key }) {
        members[index].value = value
      } else {
        members.append(Parameter(key: key, value: value))
      }
    }
  }

  /// An item: a bare item and its parameters (section 3.3).
  public struct Item: Sendable, Hashable {
    public var value: BareItem
    public var parameters: Parameters

    public init(_ value: BareItem, parameters: Parameters = Parameters()) {
      self.value = value
      self.parameters = parameters
    }
  }

  /// An inner list: items and the list's parameters (section 3.1.1).
  public struct InnerList: Sendable, Hashable {
    public var items: [Item]
    public var parameters: Parameters

    public init(_ items: [Item], parameters: Parameters = Parameters()) {
      self.items = items
      self.parameters = parameters
    }
  }

  /// A member of a list or a dictionary: an item or an inner list.
  public enum Member: Sendable, Hashable {
    case item(Item)
    case innerList(InnerList)
  }

  /// A list (section 3.1).
  public struct List: Sendable, Hashable {
    public var members: [Member]

    public init(_ members: [Member] = []) {
      self.members = members
    }
  }

  /// One member of a dictionary: a key and its value.
  public struct DictionaryMember: Sendable, Hashable {
    public var key: String
    public var value: Member

    public init(key: String, value: Member) {
      self.key = key
      self.value = value
    }
  }

  /// A dictionary, an ordered map of keys to members (section 3.2).
  public struct Dictionary: Sendable, Hashable {
    public var members: [DictionaryMember]

    public init(_ members: [DictionaryMember] = []) {
      self.members = members
    }

    /// The value of the member named `key`.
    public subscript(key: String) -> Member? {
      members.first { $0.key == key }?.value
    }

    /// Sets a member, overwriting an existing one in place, as parsing does (4.2.2 step 2).
    mutating func set(_ key: String, to value: Member) {
      if let index = members.firstIndex(where: { $0.key == key }) {
        members[index].value = value
      } else {
        members.append(DictionaryMember(key: key, value: value))
      }
    }
  }
}

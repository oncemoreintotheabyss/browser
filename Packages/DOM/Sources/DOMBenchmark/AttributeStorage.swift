import DOM

/// How a row arena keeps its elements' names and attributes, the part of
/// `DOMTree`'s storage the attribute candidates compare. Names and attributes
/// are strings and ``Attribute`` values, as in `DOMTree`, not the integers the
/// storage candidates use.
protocol AttributeStorage {
  static var title: String { get }

  init()

  /// Adds an element with no attributes and returns where its record is.
  mutating func addElement(localName: String, namespace: String?) -> UInt32

  /// Adds `attribute` at the end of the attributes of the element at `record`.
  mutating func append(_ attribute: Attribute, toElementAt record: UInt32)

  /// The local name of the element at `record`.
  func localName(ofElementAt record: UInt32) -> String

  /// The value of the attribute with this local name and no namespace.
  func value(ofAttribute localName: String, ofElementAt record: UInt32) -> String?
}

/// What `DOMTree` did before: each element record owns an array of its
/// attributes, so every element with attributes makes one heap allocation.
struct AttributeListPerElement: AttributeStorage {
  struct Record {
    var namespace: String?
    var prefix: String?
    var localName: String
    var attributes: [Attribute] = []
  }

  static let title = "arena, string names, attribute list per element"

  private var records: ContiguousArray<Record> = []

  mutating func addElement(localName: String, namespace: String?) -> UInt32 {
    records.append(Record(namespace: namespace, localName: localName))
    return UInt32(records.count - 1)
  }

  mutating func append(_ attribute: Attribute, toElementAt record: UInt32) {
    records[Int(record)].attributes.append(attribute)
  }

  func localName(ofElementAt record: UInt32) -> String {
    records[Int(record)].localName
  }

  func value(ofAttribute localName: String, ofElementAt record: UInt32) -> String? {
    records[Int(record)].attributes.first { $0.localName == localName && $0.namespace == nil }?
      .value
  }
}

/// The candidate: every attribute of every element in one array owned by the
/// tree, and each element record holding the range of its own. An element
/// whose range is not at the end of the array moves it there to grow; the
/// parser adds an element's attributes right after creating it, so its range
/// is at the end and nothing moves.
struct AttributesInOneArray: AttributeStorage {
  struct Record {
    var namespace: String?
    var prefix: String?
    var localName: String
    var attributeStart: UInt32 = 0
    var attributeCount: UInt32 = 0
  }

  static let title = "arena, string names, attributes in one array"

  private var records: ContiguousArray<Record> = []
  private var attributes: ContiguousArray<Attribute> = []

  mutating func addElement(localName: String, namespace: String?) -> UInt32 {
    records.append(
      Record(namespace: namespace, localName: localName, attributeStart: UInt32(attributes.count))
    )
    return UInt32(records.count - 1)
  }

  mutating func append(_ attribute: Attribute, toElementAt record: UInt32) {
    let start = Int(records[Int(record)].attributeStart)
    let count = Int(records[Int(record)].attributeCount)
    if start + count != attributes.count {
      attributes.append(contentsOf: attributes[start..<(start + count)])
      records[Int(record)].attributeStart = UInt32(attributes.count - count)
    }
    attributes.append(attribute)
    records[Int(record)].attributeCount += 1
  }

  func localName(ofElementAt record: UInt32) -> String {
    records[Int(record)].localName
  }

  func value(ofAttribute localName: String, ofElementAt record: UInt32) -> String? {
    let start = Int(records[Int(record)].attributeStart)
    let end = start + Int(records[Int(record)].attributeCount)
    return attributes[start..<end].first { $0.localName == localName && $0.namespace == nil }?
      .value
  }
}

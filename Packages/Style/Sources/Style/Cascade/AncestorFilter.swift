import DOM
import Infra
import Selectors

/// A counting Bloom filter of the local names, IDs, and classes of the
/// ancestors of the element being styled, kept up to date as the tree walk
/// enters and leaves elements.
///
/// A selector such as `.sidebar .widget a` can only match an `a` with a
/// `.sidebar` and a `.widget` among its ancestors. When the filter says one
/// of them is certainly absent, the selector is rejected without walking up
/// the tree. A Bloom filter can say "maybe" for something absent, never
/// "no" for something present, so it never rejects a match: the matcher
/// still decides. WebKit, Blink, and Gecko all do this.
///
/// Names are hashed in ASCII lowercase, so that the filter is a necessary
/// condition whether the document matches case-sensitively or not.
struct AncestorFilter {
  /// 2^12 counters, addressed by two 12-bit slices of each hash.
  private static let slotBits = 12
  /// Counters wide enough that no document is deep enough to wrap one.
  private var counters = [UInt32](repeating: 0, count: 1 << slotBits)
  /// The hashes each entered element added, to remove when it is left.
  private var stack: [[UInt32]] = []

  /// The hashes of what an element contributes: its local name, ID, and
  /// classes.
  static func hashes(of element: NodeID, in tree: DOMTree) -> [UInt32] {
    var hashes: [UInt32] = []
    if let name = tree.localName(of: element) { hashes.append(hash(name)) }
    if let id = tree.id(of: element) { hashes.append(hash(id)) }
    if let classes = tree.attribute(localName: "class", namespace: nil, of: element) {
      // Each class hashed from the attribute's bytes, without making a
      // string of it.
      for name in classes.utf8.split(whereSeparator: \.isASCIIWhitespaceByte) {
        hashes.append(hash(bytes: name))
      }
    }
    return hashes
  }

  /// The hashes of what a selector's subject needs among its ancestors:
  /// the type, ID, and classes of each compound selector reached from the
  /// subject through a child or descendant combinator, at most four.
  static func ancestorHashes(of selector: ComplexSelector) -> [UInt32] {
    var hashes: [UInt32] = []
    for index in selector.combinators.indices.reversed() {
      let combinator = selector.combinators[index]
      guard combinator == .child || combinator == .descendant else { continue }
      let compound = selector.compounds[index]
      if let name = compound.typeSelector?.localName {
        hashes.append(hash(name.asciiLowercaseName))
      }
      for subclass in compound.subclassSelectors {
        switch subclass {
        case .class(let name), .id(let name): hashes.append(hash(name))
        default: break
        }
      }
      if hashes.count >= 4 { break }
    }
    return Array(hashes.prefix(4))
  }

  /// FNV-1a over the ASCII-lowercased UTF-8 bytes.
  static func hash(_ name: String) -> UInt32 {
    hash(bytes: name.utf8)
  }

  static func hash(bytes: some Sequence<UInt8>) -> UInt32 {
    var hash: UInt32 = 2_166_136_261
    for byte in bytes {
      let folded = (0x41...0x5A).contains(byte) ? byte + 0x20 : byte
      hash = (hash ^ UInt32(folded)) &* 16_777_619
    }
    return hash
  }

  private static func slots(_ hash: UInt32) -> (Int, Int) {
    let mask = UInt32((1 << slotBits) - 1)
    return (Int(hash & mask), Int((hash >> UInt32(slotBits)) & mask))
  }

  mutating func push(_ hashes: [UInt32]) {
    for hash in hashes {
      let (first, second) = Self.slots(hash)
      counters[first] &+= 1
      counters[second] &+= 1
    }
    stack.append(hashes)
  }

  mutating func pop() {
    guard let hashes = stack.popLast() else { return }
    for hash in hashes {
      let (first, second) = Self.slots(hash)
      counters[first] &-= 1
      counters[second] &-= 1
    }
  }

  /// False when some hash is certainly not among the ancestors.
  func mayContainAll(_ hashes: [UInt32]) -> Bool {
    hashes.allSatisfy { hash in
      let (first, second) = Self.slots(hash)
      return counters[first] != 0 && counters[second] != 0
    }
  }
}

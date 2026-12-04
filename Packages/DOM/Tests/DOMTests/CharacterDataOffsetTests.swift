import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/CharacterData-substringData.html, CharacterData-appendData.html,
// CharacterData-insertData.html, CharacterData-deleteData.html, and
// CharacterData-replaceData.html. Each upstream test runs for a text node and
// a comment, and so does each test here. The conversion of JavaScript numbers
// to `unsigned long` (the "very large" and "negative" offsets) belongs to the
// bindings and is not ported; the tests of surrogate pairs split by an offset
// (CharacterData-surrogates.html) need lone surrogates, which a Swift `String`
// cannot hold (see the package's `AGENT.md`).
@Suite struct CharacterDataOffsetTests {
  enum Kind: CaseIterable, Sendable {
    case comment
    case text
  }

  var tree = DOMTree()
  let document: NodeID

  init() {
    document = tree.createDocument(language: .html)
  }

  /// A node of `kind` holding "test".
  mutating func node(_ kind: Kind) -> NodeID {
    switch kind {
    case .comment: tree.createComment("test", in: document)
    case .text: tree.createTextNode("test", in: document)
    }
  }

  // ".substringData() with invalid offset"
  @Test(arguments: Kind.allCases)
  mutating func substringDataWithInvalidOffset(kind: Kind) {
    let node = node(kind)
    for offset in [5, 6, -1] {
      #expect(throws: DOMError.indexSize) {
        try tree.substringData(of: node, offset: offset, count: 0)
      }
    }
  }

  // ".substringData() with in-bounds offset", "with zero count", "with
  // in-bounds count", "with large count", "with non-ASCII data"
  @Test(arguments: Kind.allCases)
  mutating func substringData(kind: Kind) throws {
    let node = node(kind)
    #expect(try tree.substringData(of: node, offset: 1, count: 1) == "e")
    #expect(try tree.substringData(of: node, offset: 4, count: 1) == "")
    #expect(try tree.substringData(of: node, offset: 2, count: 0) == "")
    #expect(try tree.substringData(of: node, offset: 0, count: 3) == "tes")
    #expect(try tree.substringData(of: node, offset: 0, count: 5) == "test")
    #expect(try tree.substringData(of: node, offset: 2, count: 20) == "st")
    tree.setData("This is the character data test, other 資料，更多文字", of: node)
    #expect(try tree.substringData(of: node, offset: 12, count: 4) == "char")
    #expect(try tree.substringData(of: node, offset: 39, count: 2) == "資料")
  }

  // ".appendData('bar')", ".appendData('')"
  @Test(arguments: Kind.allCases)
  mutating func appendData(kind: Kind) {
    let node = node(kind)
    tree.appendData("bar", to: node)
    #expect(tree.data(of: node) == "testbar")
    tree.appendData("", to: node)
    #expect(tree.data(of: node) == "testbar")
  }

  // ".insertData() out of bounds", "negative out of bounds"
  @Test(arguments: Kind.allCases)
  mutating func insertDataOutOfBounds(kind: Kind) {
    let node = node(kind)
    for offset in [5, -1] {
      var copy = tree
      #expect(throws: DOMError.indexSize) { try copy.insertData("x", at: offset, into: node) }
    }
    #expect(tree.data(of: node) == "test")
  }

  // ".insertData('')", "at the start", "in the middle", "at the end", "with
  // non-BMP data"
  @Test(arguments: Kind.allCases)
  mutating func insertData(kind: Kind) throws {
    let node = node(kind)
    try tree.insertData("", at: 0, into: node)
    #expect(tree.data(of: node) == "test")
    try tree.insertData("X", at: 0, into: node)
    #expect(tree.data(of: node) == "Xtest")
    try tree.insertData("Y", at: 3, into: node)
    #expect(tree.data(of: node) == "XteYst")
    try tree.insertData("ing", at: 6, into: node)
    #expect(tree.data(of: node) == "XteYsting")
    tree.setData("🌠 test 🌠 TEST", of: node)
    try tree.insertData("--", at: 5, into: node)
    #expect(tree.data(of: node) == "🌠 te--st 🌠 TEST")
  }

  // ".deleteData() out of bounds"
  @Test(arguments: Kind.allCases)
  mutating func deleteDataOutOfBounds(kind: Kind) {
    let node = node(kind)
    for offset in [5, -1] {
      var copy = tree
      #expect(throws: DOMError.indexSize) {
        try copy.deleteData(of: node, offset: offset, count: 10)
      }
    }
  }

  // ".deleteData() at the start", "at the end", "in the middle", "with zero
  // count", "with small negative count", "with non-BMP data"
  @Test(arguments: Kind.allCases)
  mutating func deleteData(kind: Kind) throws {
    let node = node(kind)
    try tree.deleteData(of: node, offset: 2, count: 0)
    #expect(tree.data(of: node) == "test")
    try tree.deleteData(of: node, offset: 1, count: 1)
    #expect(tree.data(of: node) == "tst")
    try tree.deleteData(of: node, offset: 2, count: 10)
    #expect(tree.data(of: node) == "ts")
    try tree.deleteData(of: node, offset: 0, count: 1)
    #expect(tree.data(of: node) == "s")
    tree.setData("test", of: node)
    try tree.deleteData(of: node, offset: 2, count: -1)
    #expect(tree.data(of: node) == "te")
    tree.setData("🌠 test 🌠 TEST", of: node)
    try tree.deleteData(of: node, offset: 5, count: 8)
    #expect(tree.data(of: node) == "🌠 teST")
  }

  // ".replaceData() with invalid offset"
  @Test(arguments: Kind.allCases)
  mutating func replaceDataWithInvalidOffset(kind: Kind) {
    let node = node(kind)
    for offset in [5, -1] {
      var copy = tree
      #expect(throws: DOMError.indexSize) {
        try copy.replaceData(of: node, offset: offset, count: 1, with: "x")
      }
    }
    #expect(tree.data(of: node) == "test")
  }

  // ".replaceData() with clamped count" through ".replaceData() with non-BMP
  // data": each starts again from "test".
  @Test(arguments: Kind.allCases)
  mutating func replaceData(kind: Kind) throws {
    struct Replacement {
      let offset: Int
      let count: Int
      let data: String
      let expected: String
    }
    let cases = [
      Replacement(offset: 2, count: 10, data: "yo", expected: "teyo"),
      Replacement(offset: 2, count: -1, data: "yo", expected: "teyo"),
      Replacement(offset: 0, count: 0, data: "yo", expected: "yotest"),
      Replacement(offset: 0, count: 2, data: "y", expected: "yst"),
      Replacement(offset: 0, count: 2, data: "yoa", expected: "yoast"),
      Replacement(offset: 1, count: 2, data: "o", expected: "tot"),
      Replacement(offset: 1, count: 1, data: "waddup", expected: "twaddupst"),
      Replacement(offset: 1, count: 20, data: "yo", expected: "tyo"),
      Replacement(offset: 4, count: 20, data: "yo", expected: "testyo"),
      Replacement(offset: 0, count: 4, data: "quux", expected: "quux"),
      Replacement(offset: 0, count: 4, data: "", expected: ""),
    ]
    for replacement in cases {
      let node = node(kind)
      try tree.replaceData(
        of: node,
        offset: replacement.offset,
        count: replacement.count,
        with: replacement.data
      )
      #expect(tree.data(of: node) == replacement.expected)
    }
    let node = node(kind)
    tree.setData("This is the character data test, append 資料，更多資料", of: node)
    try tree.replaceData(of: node, offset: 33, count: 6, with: "other")
    try tree.replaceData(of: node, offset: 44, count: 2, with: "文字")
    #expect(tree.data(of: node) == "This is the character data test, other 資料，更多文字")
    tree.setData("🌠 test 🌠 TEST", of: node)
    try tree.replaceData(of: node, offset: 5, count: 8, with: "--")
    #expect(tree.data(of: node) == "🌠 te--ST")
  }

  // The length is counted in UTF-16 code units.
  @Test(arguments: Kind.allCases)
  mutating func length(kind: Kind) {
    let node = node(kind)
    tree.setData("🌠 te", of: node)
    #expect(tree.dataLength(of: node) == 5)
    #expect(tree.dataLength(of: document) == nil)
  }

  // Each change is recorded with the data before it.
  @Test(arguments: Kind.allCases)
  mutating func changesAreRecorded(kind: Kind) throws {
    let node = node(kind)
    tree.startRecordingChanges()
    tree.appendData("s", to: node)
    try tree.deleteData(of: node, offset: 0, count: 1)
    let changes = tree.takeChanges()
    #expect(
      changes == [
        .characterDataChanged(node, oldValue: "test"),
        .characterDataChanged(node, oldValue: "tests"),
      ])
  }
}

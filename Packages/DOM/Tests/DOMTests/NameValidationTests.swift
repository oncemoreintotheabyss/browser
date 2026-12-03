import Testing

@testable import DOM

// Ported from web-platform-tests at 81d7e265a21b36ca4e752e6359d2024d8fffba78,
// dom/nodes/name-validation.html. The upstream test builds its inputs from
// every ASCII code point; so does this one.
@Suite struct NameValidationTests {
  static let asciiAndLatin1: [Unicode.Scalar] =
    (0..<0x80).compactMap { Unicode.Scalar(UInt32($0)) } + ["d"]
  static let smallEmoji = "smallEmoji🆖"
  static let bigEmoji = "bigEmoji🅱️"
  static let validElementLocalNamesShortened = ["div", "latin1d", smallEmoji, bigEmoji]
  static let invalidElementLocalNamesShortened = [
    "", "space ", "newline\n", "null\0", ":soh\u{1}", "5",
  ]

  static func isASCIIAlpha(_ scalar: Unicode.Scalar) -> Bool {
    (0x41...0x5A).contains(scalar.value) || (0x61...0x7A).contains(scalar.value)
  }

  static func isASCIIDigit(_ scalar: Unicode.Scalar) -> Bool {
    (0x30...0x39).contains(scalar.value)
  }

  static func isASCIIWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    [0x9, 0xA, 0xC, 0xD, 0x20].contains(scalar.value)
  }

  static func string(_ scalars: Unicode.Scalar...) -> String {
    var string = ""
    string.unicodeScalars.append(contentsOf: scalars)
    return string
  }

  @Test func validAndInvalidCharactersInCreateElement() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    var valid = Self.validElementLocalNamesShortened
    var invalid = Self.invalidElementLocalNamesShortened
    for first in Self.asciiAndLatin1 {
      for second in Self.asciiAndLatin1 {
        let name = Self.string(first, second)
        let value = second.value
        let isValid: Bool
        if Self.isASCIIAlpha(first) {
          isValid =
            !(value == 0 || value == 0x2F || value == 0x3E || Self.isASCIIWhitespace(second))
        } else if first.value == 0x3A || first.value == 0x5F || first.value >= 0x80 {
          isValid =
            Self.isASCIIAlpha(second) || Self.isASCIIDigit(second) || value == 0x2D || value == 0x2E
            || value == 0x3A || value == 0x5F || value >= 0x80
        } else {
          isValid = false
        }
        if isValid { valid.append(name) } else { invalid.append(name) }
      }
    }
    for name in valid {
      _ = try tree.createElement(name, in: document)
    }
    for name in invalid {
      #expect(throws: DOMError.invalidCharacter, "\(Array(name.unicodeScalars))") {
        try tree.createElement(name, in: document)
      }
    }
  }

  @Test func validAndInvalidCharactersInCreateElementNS() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    var validPrefixes = [Self.smallEmoji, Self.bigEmoji]
    var invalidPrefixes = [""]
    for scalar in Self.asciiAndLatin1 {
      let value = scalar.value
      if value == 0 || Self.isASCIIWhitespace(scalar) || value == 0x2F || value == 0x3E {
        invalidPrefixes.append(Self.string(scalar))
      } else if value != 0x3A {
        validPrefixes.append(Self.string(scalar))
      }
    }
    for prefix in validPrefixes {
      for name in Self.validElementLocalNamesShortened {
        _ = try tree.createElement(
          qualifiedName: "\(prefix):\(name)",
          namespace: "namespaceuri",
          in: document
        )
      }
      for name in Self.invalidElementLocalNamesShortened {
        #expect(throws: DOMError.invalidCharacter) {
          try tree.createElement(
            qualifiedName: "\(prefix):\(name)",
            namespace: "namespaceuri",
            in: document
          )
        }
      }
    }
    for prefix in invalidPrefixes {
      for name in Self.validElementLocalNamesShortened + Self.invalidElementLocalNamesShortened {
        #expect(throws: DOMError.invalidCharacter) {
          try tree.createElement(
            qualifiedName: "\(prefix):\(name)",
            namespace: "namespaceuri",
            in: document
          )
        }
      }
    }
  }

  @Test func validAndInvalidCharactersInSetAttribute() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    var valid = ["attr", "latin1d", Self.smallEmoji, Self.bigEmoji]
    var invalid = ["", "space ", "newline\n", "null\0"]
    for scalar in Self.asciiAndLatin1 {
      let value = scalar.value
      let isInvalid =
        value == 0 || Self.isASCIIWhitespace(scalar) || value == 0x2F || value == 0x3E
        || value == 0x3D
      if isInvalid {
        invalid.append(Self.string(scalar))
      } else {
        valid.append(Self.string(scalar))
      }
    }
    for name in valid {
      let element = try tree.createElement("div", in: document)
      try tree.setAttribute(name, "value", on: element)
    }
    for name in invalid {
      let element = try tree.createElement("div", in: document)
      #expect(throws: DOMError.invalidCharacter, "\(Array(name.unicodeScalars))") {
        try tree.setAttribute(name, "value", on: element)
      }
    }
  }

  @Test func validAndInvalidCharactersInSetAttributeNS() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let element = try tree.createElement("div", in: document)
    for prefix in [Self.smallEmoji, Self.bigEmoji, "a", "=", "5"] {
      for name in ["attr", "latin1d", Self.smallEmoji, Self.bigEmoji] {
        try tree.setAttribute(
          qualifiedName: "\(prefix):\(name)",
          namespace: "namespaceuri",
          value: "value",
          on: element
        )
      }
      for name in ["", "space ", "newline\n", "null\0"] {
        #expect(throws: DOMError.invalidCharacter) {
          try tree.setAttribute(
            qualifiedName: "\(prefix):\(name)",
            namespace: "namespaceuri",
            value: "value",
            on: element
          )
        }
      }
    }
  }

  @Test func validAndInvalidCharactersInCreateDocumentType() throws {
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    _ = try tree.createDocumentType(validating: "", in: document)
    for scalar in Self.asciiAndLatin1 {
      let name = Self.string(scalar)
      if scalar.value == 0 || Self.isASCIIWhitespace(scalar) || scalar.value == 0x3E {
        #expect(throws: DOMError.invalidCharacter) {
          try tree.createDocumentType(validating: name, in: document)
        }
      } else {
        _ = try tree.createDocumentType(validating: name, in: document)
      }
    }
  }

  // XML 1.0, production [5] Name. Not from web-platform-tests.
  @Test(arguments: [
    ("xml-stylesheet", true),
    (":a", true),
    ("_a", true),
    ("a.b-c·d", true),
    ("é", true),
    ("", false),
    ("-a", false),
    ("1a", false),
    (".a", false),
    ("a b", false),
    ("a\u{D7}", false),
    ("\u{300}a", false),
  ])
  func xmlName(name: String, isValid: Bool) {
    #expect(NameValidation.isXMLName(name) == isValid)
  }
}

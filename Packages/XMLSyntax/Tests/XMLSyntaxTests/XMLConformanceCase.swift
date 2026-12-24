import ConformanceRunner

/// One `TEST` of the W3C XML Conformance Test Suite, as its catalog describes it.
struct XMLConformanceCase {
  /// The test's `ID`.
  var id: String
  /// `valid`, `invalid`, `not-wf`, or `error`.
  var type: String
  /// The test document, relative to its catalog.
  var uri: String
  /// The recommendation it tests, such as `XML1.0` or `NS1.1`; `XML1.0` when not given.
  var recommendation: String
  /// The XML version it applies to, when given.
  var version: String?
  /// The editions of XML 1.0 it applies to, such as `1 2 3 4`, when given.
  var edition: String?
  /// `no` when it is to be parsed without namespaces.
  var namespace: String?
  /// Which external entities the test refers to: `none`, `general`, `parameter`, or `both`.
  var entities: String

  init(attributes: [String: String]) {
    id = attributes["ID"] ?? ""
    type = attributes["TYPE"] ?? ""
    uri = attributes["URI"] ?? ""
    recommendation = attributes["RECOMMENDATION"] ?? "XML1.0"
    version = attributes["VERSION"]
    edition = attributes["EDITION"]
    namespace = attributes["NAMESPACE"]
    entities = attributes["ENTITIES"] ?? "none"
  }

  /// Why the test does not run, when it tests something decided against, or has nothing to
  /// check.
  var skipReason: SkipReason? {
    if type == "error" {
      return .other("an error a processor may report or not, so nothing to check")
    }
    if isXML11 {
      return .notSupported(
        decision: Self.decision("out-of-scope-xml-1-1-xinclude-xpath-xslt-catalogs"))
    }
    if type == "invalid" {
      return .notSupported(decision: Self.decision("no-validation-but-the-internal-subset-is-read"))
    }
    if namespace == "no" || isEarlierEditionOnly {
      return .notSupported(
        decision: Self.decision("strict-xml-1-0-and-namespaces-fatal-at-the-first"))
    }
    return nil
  }

  static func decision(_ name: String) -> String {
    "XMLSyntax decisions/\(name).md"
  }

  private var isXML11: Bool {
    recommendation == "XML1.1" || recommendation == "NS1.1" || version == "1.1"
  }

  private var isEarlierEditionOnly: Bool {
    guard let edition else { return false }
    return !edition.split(separator: " ").contains("5")
  }
}

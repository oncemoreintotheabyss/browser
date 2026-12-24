/// Where a ratchet's results go on the conformance site, and which upstream file or directory
/// they measure.
public struct ReportRow: Hashable, Sendable {
  /// The areas the report adds up.
  public enum Area: String, Sendable {
    case css = "CSS"
    case encoding = "Encoding"
    case html = "HTML"
    case infra = "Infra"
    case javaScript = "JavaScript"
    case networking = "Networking"
    case text = "Text"
    case url = "URL"
    case xml = "XML"
  }

  /// The label of the report's row, such as `wpt url`. Results with the same name add up to one
  /// row, so a suite run file by file reports each file under one name.
  public var name: String

  public var area: Area

  /// The suite's folder in the package's `Suites/`, such as `wpt`. Its pinned commit is read
  /// from there.
  public var suite: String

  /// The upstream file or directory inside the suite, such as
  /// `url/resources/urltestdata.json`.
  public var path: String

  /// The spec the row measures, by its shortname in w3c/browser-specs (`url`, `css-color-4`,
  /// `ecmascript`), so that the report can show how mature it is upstream. Nil when the row
  /// does not say.
  public var spec: String?

  /// The standing of every case of the row whose own standing is not given, when it differs
  /// from the spec's: for a web-platform-tests file, `CaseStanding(webPlatformTestPath: path)`.
  public var standing: CaseStanding?

  /// Whether the row measures tests written in this repo rather than an upstream suite's. A
  /// home-grown row's `suite` is a folder in the package's `Tests/Fixtures/`, it has no pinned
  /// commit, and the site marks it so that nobody takes it for an upstream suite.
  public var isHomeGrown: Bool

  public init(
    name: String, area: Area, suite: String, path: String, spec: String? = nil,
    standing: CaseStanding? = nil, isHomeGrown: Bool = false
  ) {
    self.name = name
    self.area = area
    self.suite = suite
    self.path = path
    self.spec = spec
    self.standing = standing
    self.isHomeGrown = isHomeGrown
  }

  /// The results, each with its standing: its own, else the row's.
  func standingOfEachCase(_ results: [CaseResult]) -> [CaseResult] {
    guard let standing else { return results }
    return results.map { result in
      var placed = result
      placed.standing = result.standing ?? standing
      return placed
    }
  }
}

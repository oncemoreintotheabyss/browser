import Foundation

/// Reads the W3C XML suite's catalogs with Foundation's `XMLParser`, until XMLSyntax can
/// (decisions/the-suite-s-catalogs-are-read-with-foundation-in-the.md).
final class XMLConformanceCatalog: NSObject, XMLParserDelegate {
  /// The `TEST` elements, in order.
  private(set) var cases: [XMLConformanceCase] = []
  /// The system identifiers of the external entities the file declares, in order: in
  /// `xmlconf.xml`, the catalogs it includes.
  private(set) var entitySystemIDs: [String] = []

  /// Reads the catalog at `url`. Some catalogs, such as Sun's, are external parsed entities
  /// rather than documents: a text declaration and then several `TEST` elements with no root.
  /// Foundation does not load external entities, so such a catalog is read inside a root
  /// element of its own.
  init(contentsOf url: URL) throws {
    super.init()
    let data = try Data(contentsOf: url)
    if parse(data) { return }
    cases = []
    entitySystemIDs = []
    let wrapped = Data("<catalog>".utf8) + Self.withoutDeclaration(data) + Data("</catalog>".utf8)
    let parser = XMLParser(data: wrapped)
    parser.delegate = self
    guard parser.parse() else {
      throw parser.parserError ?? CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url])
    }
  }

  private func parse(_ data: Data) -> Bool {
    let parser = XMLParser(data: data)
    // Foundation reports external entity declarations only when it may resolve them. The
    // catalogs are trusted files of the pinned suite.
    parser.shouldResolveExternalEntities = true
    parser.delegate = self
    return parser.parse()
  }

  /// The data after its XML or text declaration, which may only come first in a document.
  private static func withoutDeclaration(_ data: Data) -> Data {
    guard data.starts(with: Data("<?xml".utf8)),
      let end = data.firstRange(of: Data("?>".utf8))
    else { return data }
    return data[end.upperBound...]
  }

  func parser(
    _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
    qualifiedName: String?, attributes: [String: String]
  ) {
    guard elementName == "TEST" else { return }
    cases.append(XMLConformanceCase(attributes: attributes))
  }

  func parser(
    _ parser: XMLParser, foundExternalEntityDeclarationWithName name: String, publicID: String?,
    systemID: String?
  ) {
    guard let systemID else { return }
    entitySystemIDs.append(systemID)
  }
}

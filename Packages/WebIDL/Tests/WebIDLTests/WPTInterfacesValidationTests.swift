import ConformanceRunner
import Foundation
import Testing
import WebIDL

/// Merges and validates all of web-platform-tests' `interfaces/` as one set of IDL fragments, the
/// way a browser would see them together. Each error expected is listed in
/// `Tests/ExpectedFailures/Validate/wpt/interfaces.txt`, one per line: listing errors rather than
/// files keeps one known error in a file such as `html.idl` from hiding new ones.
@Suite struct WPTInterfacesValidationTests {
  static func model() throws -> IDLModel {
    let files = try Suite.files(in: "wpt/interfaces", suffix: ".idl")
    let fragments = try files.map {
      IDLParser(source: try Suite.text(of: $0), sourceName: $0.lastPathComponent).parse()
    }
    return IDLModel(fragments: fragments)
  }

  @Test func everyFileValidates() throws {
    let files = try Suite.files(in: "wpt/interfaces", suffix: ".idl").map(\.lastPathComponent)
    let model = try Self.model()
    let errors = model.errors
    let failingFiles = Set(errors.map(\.location.sourceName))
    print(
      "wpt/interfaces: \(files.count - failingFiles.count) / \(files.count) files without errors")
    var counts: [String: Int] = [:]
    for error in errors {
      counts[error.rule, default: 0] += 1
    }
    print(
      counts.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: "\n"))
    if ProcessInfo.processInfo.environment["WEBIDL_PRINT_DIAGNOSTICS"] != nil {
      print(model.diagnostics.map(\.description).joined(separator: "\n"))
    }
    print("wpt/interfaces: \(Self.totals(model))")
    // Only the errors are known, not every check that passed, so the list is held but not
    // reported: an error that goes away names no case, and comes off the list.
    let outcomes = Set(errors.map(\.description)).sorted().map {
      CaseResult(id: $0, outcome: .fail(expected: "no error", actual: "this error"))
    }
    var ratchet = Ratchet(
      row: ReportRow(
        name: "wpt interfaces validate", area: .javaScript, suite: "wpt", path: "interfaces",
        spec: "webidl"),
      folders: Suite.folders.keepingLists(under: "Validate"))
    ratchet.isReported = false
    try ratchet.check(outcomes)
  }

  /// The number of merged definitions and of members across them.
  static func totals(_ model: IDLModel) -> String {
    let definitions =
      model.interfaces.count + model.interfaceMixins.count + model.namespaces.count
      + model.dictionaries.count + model.enumerations.count + model.typedefs.count
      + model.callbackFunctions.count + model.callbackInterfaces.count
    let interfaceMembers = model.interfaces.values.reduce(0) { $0 + $1.members.count }
    let namespaceMembers = model.namespaces.values.reduce(0) { $0 + $1.members.count }
    let dictionaryMembers = model.dictionaries.values.reduce(0) { $0 + $1.members.count }
    return "\(definitions) merged definitions (\(model.interfaces.count) interfaces), "
      + "\(interfaceMembers) interface members with mixins included, \(namespaceMembers) namespace members, "
      + "\(dictionaryMembers) dictionary members"
  }
}

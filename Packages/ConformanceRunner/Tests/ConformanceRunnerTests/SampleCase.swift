import ConformanceRunner
import Foundation

/// A case of the fixture data file `Checkouts/0123abc/data/cases.json`.
struct SampleCase: Decodable {
  var input: String
  var output: String

  static let row = ReportRow(
    name: "sample data", area: .text, suite: "sample", path: "data/cases.json")

  static func adapter(_ folders: PackageFolders) -> JSONDataFile<SampleCase> {
    JSONDataFile(file: folders.upstream(row)) { $0.input }
  }
}

import ConformanceRunner
import Foundation
import Testing

struct JSONDataFileTests {
  @Test func findsEveryCaseButNotTheComments() throws {
    let cases = try SampleCase.adapter(Fixtures.packageFolders()).cases()
    #expect(cases.map(\.input.output) == ["A", "B", "C", "A"])
  }

  @Test func keepsRepeatedIDsApartInSuiteOrder() throws {
    let cases = try SampleCase.adapter(Fixtures.packageFolders()).cases()
    #expect(cases.map(\.id) == ["a", "b", "c", "a (2)"])
  }

  @Test func throwsForAMissingFile() {
    let adapter = JSONDataFile<SampleCase>(file: Fixtures.folder.appending(path: "missing.json")) {
      $0.input
    }
    #expect(throws: (any Error).self) { try adapter.cases() }
  }

  @Test func preparesTheBytesBeforeDecoding() throws {
    let adapter = JSONDataFile<SampleCase>(
      file: Fixtures.packageFolders().upstream(SampleCase.row),
      preparing: {
        Data(String(decoding: $0, as: UTF8.self).replacing("\"b\"", with: "\"z\"").utf8)
      },
      id: { $0.input }
    )
    #expect(try adapter.cases().map(\.id) == ["a", "z", "c", "a (2)"])
  }

  @Test func oneLineIDsEscapeWhatAListLineCannotHold() {
    #expect(CaseID.oneLine("a\nb", "c\\d") == "a\\u{A}b | c\\u{5C}d")
  }
}

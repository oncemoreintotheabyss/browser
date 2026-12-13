import ConformanceRunner

/// ConformanceRunner's adapter for one web-platform-tests file: its cases are the subtests
/// `WPTSubtestCounter` finds, by name, each carrying its name as input. A file in which none
/// is found still holds one test, as a reftest does, so it is one case named by its path.
///
/// A package runs a file it does not run yet as a skip per case, and a file it ports by hand as
/// its ported subtests matched by name, with the rest skipped.
public struct WPTSubtestCases: SuiteAdapter {
  public var file: WPTTestFile

  public init(file: WPTTestFile) {
    self.file = file
  }

  public func cases() throws -> [TestCase<String>] {
    let names = try WPTSubtestCounter().count(file).names
    guard !names.isEmpty else { return [TestCase(id: file.path, input: file.path)] }
    // A name registered twice is two subtests, kept apart as ConformanceRunner's data files do.
    var seen: [String: Int] = [:]
    return names.map { name in
      let id = CaseID.oneLine(name)
      seen[id, default: 0] += 1
      let count = seen[id, default: 1]
      return TestCase(id: count == 1 ? id : "\(id) (\(count))", input: name)
    }
  }
}

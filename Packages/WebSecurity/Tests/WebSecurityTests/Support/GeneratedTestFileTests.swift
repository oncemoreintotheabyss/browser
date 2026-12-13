import Testing

@Suite struct GeneratedTestFileTests {
  @Test func readsTheScenariosAndTheMetaPolicy() throws {
    let file = try GeneratedTestFile(path: "mixed-content/gen/top.meta/opt-in/fetch.https.html")

    #expect(file.policy == "block-all-mixed-content")
    #expect(file.isPolicyInMeta)
    #expect(file.scenarios.count == 5)
    #expect(file.scenarios.first?.expectation == "allowed")
    #expect(file.scenarios.first?.origin == "same-https")
    #expect(file.scenarios.first?.redirection == "no-redirect")
    #expect(file.scenarios.first?.sourceScheme == "https")
    #expect(file.scenarios.first?.subresource == "fetch")
    #expect(file.scenarios.first?.description.hasPrefix("Mixed-Content: Expects allowed") == true)
  }

  @Test func readsTheHeaderPolicy() throws {
    let file = try GeneratedTestFile(
      path: "upgrade-insecure-requests/gen/top.http-rp/upgrade/fetch.https.html")

    #expect(file.policy == "upgrade-insecure-requests")
    #expect(file.isPolicyInMeta == false)
    #expect(file.scenarios.isEmpty == false)
  }

  @Test func readsNoPolicyWhenThereIsNone() throws {
    let file = try GeneratedTestFile(path: "mixed-content/gen/top.meta/unset/fetch.https.html")

    #expect(file.policy == nil)
  }

  @Test func findsTheTopLevelFilesOfADirectory() throws {
    let paths = try GeneratedTestFile.topLevelPaths(in: "mixed-content")

    #expect(paths.count == 90)
    #expect(paths.contains("mixed-content/gen/top.http-rp/opt-in/xhr.https.html"))
  }
}

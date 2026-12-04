import Testing

@testable import HeadlessShell

@Suite struct OptionsTests {
  @Test func defaultsToAnOutlineOfStandardInputWithoutScripting() throws {
    let options = try Options(arguments: [])

    #expect(options == Options())
    #expect(options.format == .outline)
    #expect(options.inputPath == nil)
    #expect(!options.isScriptingEnabled)
  }

  @Test func readsEveryOption() throws {
    let arguments = [
      "--format", "html5lib", "--fragment", "svg path", "--scripting", "on", "a.html",
    ]
    let options = try Options(arguments: arguments)

    #expect(options.format == .html5lib)
    #expect(options.fragmentContext == "svg path")
    #expect(options.isScriptingEnabled)
    #expect(options.inputPath == "a.html")
  }

  @Test func takesADashForStandardInput() throws {
    #expect(try Options(arguments: ["-"]).inputPath == "-")
  }

  @Test func showsHelp() throws {
    #expect(try Options(arguments: ["--help"]).isShowingHelp)
  }

  @Test func refusesAnUnknownOption() {
    #expect(throws: Options.UsageError(message: "unknown option --verbose")) {
      try Options(arguments: ["--verbose"])
    }
  }

  @Test func refusesAMissingValue() {
    #expect(throws: Options.UsageError(message: "--format needs a value")) {
      try Options(arguments: ["--format"])
    }
  }

  @Test func refusesTwoFiles() {
    #expect(throws: Options.UsageError(message: "only one file can be given")) {
      try Options(arguments: ["a.html", "b.html"])
    }
  }

  @Test func refusesAnUnknownScriptingValue() {
    #expect(throws: Options.UsageError(message: "--scripting takes on or off, not yes")) {
      try Options(arguments: ["--scripting", "yes"])
    }
  }
}

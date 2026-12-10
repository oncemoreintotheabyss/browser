import DOM
import DocumentParser
import Style
import StyleOutput
import Testing

/// The `scripting` media feature (Media Queries 5, section 9.1) follows the environment, and
/// with scripting enabled the HTML user agent stylesheet hides `noscript`:
/// `Tests/Fixtures/Scripting/noscript.html`.
struct ScriptingMediaFeatureTests {
  private func styles(
    _ id: String, scripting: MediaScripting
  ) throws -> ComputedStyle {
    var tree = DocumentTree()
    let isScriptingEnabled = scripting == .enabled
    let document = tree.parseDocument(
      try Fixtures.text("Scripting/noscript.html"), isScriptingEnabled: isScriptingEnabled)
    let dom = tree.dom
    let resolver = StyleResolver(
      stylesheets: [Stylesheet.userAgentHTML]
        + DocumentStylesheets.authorStylesheets(in: dom, document: document),
      environment: MediaEnvironment(width: 800, height: 600, scripting: scripting))
    let styled = resolver.style(dom, document: document)
    let element = try #require(
      dom.descendants(of: document).first { dom.attribute("id", of: $0) == id })
    return try #require(styled.style(of: element))
  }

  private func red(_ color: AbsoluteColor) -> Int {
    Int((color.red * 255).rounded())
  }

  @Test func scriptingMatchesWhenTheEnvironmentRunsScripts() throws {
    #expect(red(try styles("probe", scripting: .enabled).color) == 1)
    #expect(red(try styles("probe", scripting: .none).color) == 2)
  }

  @Test func noscriptIsHiddenWithScriptingEnabled() throws {
    #expect(try styles("notice", scripting: .enabled).display == .none)
    #expect(try styles("notice", scripting: .none).display != .none)
  }

  @Test func theEnvironmentHasNoScriptingUnlessItSaysSo() {
    #expect(MediaEnvironment(width: 800, height: 600).scripting == .none)
  }
}

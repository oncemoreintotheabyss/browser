import Cookies
import DocumentLoader
import Fetch
import Testing

@testable import SwiftEngine

/// An engine that fetches through Fetch gives it JSParser for opaque-response blocking's last
/// step, so a "no-cors" body that is not a script is blocked.
@Suite struct SwiftEngineJavaScriptSyntaxTests {
  static func syntax(_ engine: SwiftEngine) throws -> any JavaScriptSyntaxChecking {
    let transport = try #require(engine.transport as? FetchTransport)
    return try #require(transport.fetcher.javaScriptSyntax)
  }

  @Test func theDefaultEngineChecksScriptsWithJSParser() throws {
    let syntax = try Self.syntax(SwiftEngine())

    #expect(syntax.parsesAsScript("var answer = 42;"))
    #expect(!syntax.parsesAsScript("this is not a script"))
  }

  @Test func anEngineWithStoresChecksScriptsToo() throws {
    let engine = SwiftEngine(cookieStore: InMemoryCookieStore())

    #expect(try Self.syntax(engine).parsesAsScript("answer();"))
  }

  @Test func aFetcherGivenItsOwnCheckKeepsIt() throws {
    let fetcher = Fetcher(javaScriptSyntax: AlwaysScript())
    let engine = SwiftEngine(transport: FetchTransport(fetcher: fetcher))

    #expect(try Self.syntax(engine) is AlwaysScript)
  }

  struct AlwaysScript: JavaScriptSyntaxChecking {
    func parsesAsScript(_ source: String) -> Bool { true }
  }
}

import ScriptEngineInterface
import Testing

@Suite struct FormEncodingTypeTests {
  @Test func anEncodingTypeIsItsEnctypeKeyword() {
    #expect(FormEncodingType(rawValue: "application/x-www-form-urlencoded") == .urlEncoded)
    #expect(FormEncodingType(rawValue: "multipart/form-data") == .multipart)
    #expect(FormEncodingType(rawValue: "text/plain") == .plainText)
    #expect(FormEncodingType(rawValue: "text/html") == nil)
  }
}

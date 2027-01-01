import DocumentMIMETypes
import ScriptEngineInterface
import Testing

/// The MIME types of a page's bodies, as its `blob()`, `formData()`, and requests ask for them.
@Suite struct PageMIMETypesTests {
  private let types = PageMIMETypes()

  @Test func aContentTypeIsExtracted() {
    let type = types.extract(
      fromContentType: "text/html;charset=gbk, multipart/form-data; boundary=x")
    #expect(type?.essence == "multipart/form-data")
    #expect(type?.parameters == ["boundary": "x"])
    #expect(type?.serialized == "multipart/form-data;boundary=x")
    #expect(types.extract(fromContentType: "nonsense") == nil)
  }

  @Test func aCharsetOtherThanUTF8IsRewritten() {
    #expect(
      types.charsetRewrittenToUTF8(inContentType: "text/plain;charset=gbk")
        == "text/plain;charset=UTF-8")
    #expect(types.charsetRewrittenToUTF8(inContentType: "text/plain;charset=utf-8") == nil)
    #expect(types.charsetRewrittenToUTF8(inContentType: "text/plain") == nil)
  }
}

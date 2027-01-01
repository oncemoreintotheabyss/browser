import DocumentForms
import ScriptEngineInterface
import Testing

/// A form submission's body through `ScriptEngineInterface`'s seam.
struct PageFormsTests {
  private let entries = [
    FormDataEntry(name: "text", value: .string("a b\nc")),
    FormDataEntry(name: "upload", value: .file(name: "x.txt", type: "", bytes: [0x21])),
  ]

  @Test func aURLEncodedSubmissionNamesItsFiles() {
    let post = PageForms().encodeSubmission(of: entries, as: .urlEncoded)

    #expect(post.body == Array("text=a+b%0D%0Ac&upload=x.txt".utf8))
    #expect(post.contentType == "application/x-www-form-urlencoded")
  }

  @Test func aPlainTextSubmissionIsALinePerEntry() {
    let post = PageForms().encodeSubmission(of: entries, as: .plainText)

    #expect(post.body == Array("text=a b\r\nc\r\nupload=x.txt\r\n".utf8))
  }

  @Test func aMultipartSubmissionsContentTypeHasItsBoundary() throws {
    let post = PageForms().encodeSubmission(of: entries, as: .multipart)
    let boundary = try #require(post.contentType.split(separator: "=").last)

    #expect(post.contentType.hasPrefix("multipart/form-data; boundary="))
    #expect(post.body.starts(with: Array("--\(boundary)\r\n".utf8)))
  }
}

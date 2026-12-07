import FormEncoding
import Testing

/// HTML's `multipart/form-data` encoding algorithm (RFC 7578).
struct MultipartFormTests {
  private let boundary = "----formdata-test"

  @Test func eachEntryIsAPartWithItsName() {
    let form = MultipartForm(
      [FormEntry(name: "q", value: "a\nb"), FormEntry(name: "say \"hi\"\r\n", value: "x")],
      boundary: boundary)

    let expected =
      "------formdata-test\r\nContent-Disposition: form-data; name=\"q\"\r\n\r\na\r\nb\r\n"
      + "------formdata-test\r\nContent-Disposition: form-data; name=\"say %22hi%22%0D%0A\"\r\n\r\nx\r\n"
      + "------formdata-test--\r\n"
    #expect(String(decoding: form.body, as: UTF8.self) == expected)
    #expect(form.contentType == "multipart/form-data; boundary=----formdata-test")
  }

  @Test func aFileCarriesItsFilenameTypeAndBytes() {
    let file = FormFile(name: "notes.txt", type: "", bytes: Array("hi\n".utf8))
    let form = MultipartForm([FormEntry(name: "upload", file: file)], boundary: boundary)

    let expected =
      "------formdata-test\r\nContent-Disposition: form-data; name=\"upload\"; filename=\"notes.txt\"\r\n"
      + "Content-Type: application/octet-stream\r\n\r\nhi\n\r\n"
      + "------formdata-test--\r\n"
    #expect(String(decoding: form.body, as: UTF8.self) == expected)
  }

  @Test func aNewBoundaryIsMadeWhenNoneIsGiven() {
    let first = MultipartForm([])
    let second = MultipartForm([])

    #expect(first.boundary.hasPrefix("----formdata-"))
    #expect(first.boundary != second.boundary)
  }
}

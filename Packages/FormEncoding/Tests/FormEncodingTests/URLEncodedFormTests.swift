import FormEncoding
import Testing

/// The URL Standard's `application/x-www-form-urlencoded` serializer, with
/// HTML's conversion of an entry list to name-value pairs.
struct URLEncodedFormTests {
  @Test func namesAndValuesArePercentEncodedAndSpacesBecomePlus() {
    let entries = [
      FormEntry(name: "q", value: "swift & café"),
      FormEntry(name: "safe", value: "a-z_A.Z*0~!'()"),
    ]

    #expect(URLEncodedForm(entries).body == "q=swift+%26+caf%C3%A9&safe=a-z_A.Z*0%7E%21%27%28%29")
  }

  @Test func newlinesBecomeCRLFBeforeEncoding() {
    let entries = [FormEntry(name: "text", value: "one\ntwo\rthree\r\nfour")]

    #expect(URLEncodedForm(entries).body == "text=one%0D%0Atwo%0D%0Athree%0D%0Afour")
  }

  @Test func aFileIsSentAsItsName() {
    let file = FormFile(name: "report.pdf", type: "application/pdf", bytes: [1, 2])

    #expect(URLEncodedForm([FormEntry(name: "upload", file: file)]).body == "upload=report.pdf")
  }

  @Test func noEntriesIsEmpty() {
    #expect(URLEncodedForm([]).body.isEmpty)
  }
}

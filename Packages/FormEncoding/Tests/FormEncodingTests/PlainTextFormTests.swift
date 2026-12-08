import FormEncoding
import Testing

/// HTML's `text/plain` encoding algorithm.
struct PlainTextFormTests {
  @Test func eachPairIsALineEndingInCRLF() {
    let entries = [FormEntry(name: "a", value: "1 2"), FormEntry(name: "b", value: "x\ny")]

    #expect(PlainTextForm(entries).body == "a=1 2\r\nb=x\r\ny\r\n")
  }
}

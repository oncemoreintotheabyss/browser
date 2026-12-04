import DOM
import DocumentParser
import Testing

@Suite struct SelectedContentTests {
  static func selectedContentText(_ html: String) -> String? {
    var tree = DocumentTree()
    let document = tree.parseDocument(html)
    guard let element = tree.dom.elements(withTagName: "selectedcontent", in: document).first
    else { return nil }
    return tree.dom.textContent(of: element)
  }

  @Test func copiesTheFirstOption() {
    let text = Self.selectedContentText("<select><button><selectedcontent></button><option>X")

    #expect(text == "X")
  }

  @Test func copiesTheLastSelectedOption() {
    let html = "<select><button><selectedcontent></button><option selected>X<option selected>Y"

    #expect(Self.selectedContentText(html) == "Y")
  }

  @Test func skipsDisabledOptions() {
    let html = "<select><button><selectedcontent></button><option disabled>X<option>Y"

    #expect(Self.selectedContentText(html) == "Y")
  }

  @Test func copiesNothingWhenTheDisplaySizeIsLarger() {
    let html = "<select size=3><button><selectedcontent></button><option>X"

    #expect(Self.selectedContentText(html) == "")
  }

  @Test func copiesTheSelectedOptionWhenSelectedContentComesLater() {
    let html = "<select><option>X</option><button><selectedcontent></button></select>"

    #expect(Self.selectedContentText(html) == "X")
  }

  @Test func leavesOutScripts() {
    let html = "<select><button><selectedcontent></button><option>a<script>b</script>c"

    #expect(Self.selectedContentText(html) == "ac")
  }

  @Test func clonesEveryOptionForMultiple() {
    let html = "<select multiple><button><selectedcontent></button><option>X<option>Y</select>"

    #expect(Self.selectedContentText(html) == "XY")
  }
}

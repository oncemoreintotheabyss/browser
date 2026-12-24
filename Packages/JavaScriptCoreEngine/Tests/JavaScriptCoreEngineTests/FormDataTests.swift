import Testing

@MainActor
@Suite struct FormDataTests {
  @Test func formDataKeepsAnOrderedListOfStringsAndFiles() throws {
    let page = DocumentPage("bindings.html")
    try page.run("formdata.js")

    #expect(
      page.messages == [
        "1 2 blob text/plain new.txt true true null",
        "a=2&c=\u{fffd} a,c [object FormData] [object FormData Iterator]",
        "a:true c:true",
        "TypeError TypeError TypeError TypeError",
      ]
    )
  }

  @Test func formDataFromAFormHoldsItsEntryListAndItsSubmitters() throws {
    let page = DocumentPage("bindings.html")
    try page.run("formdata-form.js")

    let start = "text=onetwo|checked=on|radio=picked|in-legend=yes|number=|color=#abcdef"
    let middle = "single=first|many=a|many=c|notes=line\nbreak|notes.dir=ltr"
    let end = "upload=application/octet-stream|outside=by attribute"
    #expect(
      page.messages == [
        "\(start)|\(middle)|\(end)",
        "\(start)|go=Go|\(middle)|\(end)",
        "\(start)|\(middle)|map.x=0|map.y=0|\(end)",
        "TypeError NotFoundError TypeError 0",
      ]
    )
  }

  @Test func submittingAFormFiresSubmitUnlessFromSubmitThenBuildsItsEntryList() throws {
    let page = DocumentPage("bindings.html")
    try page.run("form-submission.js")

    #expect(
      page.messages == [
        "[object HTMLFormElement] formdata:kept,yes",
        "submit:SubmitEvent:none:true:true:true formdata:kept,yes",
        "submit:SubmitEvent:go:true:true:true",
        "TypeError NotFoundError go null",
      ]
    )
  }

  @Test func clickFiresASyntheticClickThatActivatesASubmitButton() throws {
    let page = DocumentPage("bindings.html")
    try page.run("click.js")

    #expect(
      page.messages == [
        "click:MouseEvent:map:true:true:true:false submit:map formdata:kept,yes|map.x,0|map.y,0",
        "click:MouseEvent:go:true:true:true:false submit:go",
        "click:MouseEvent:plain:true:true:true:false",
        "",
        "click:MouseEvent:label:true:true:true:false submit:go",
        "click:MouseEvent:go:true:true:true:false",
      ]
    )
  }

  @Test func buildingAFormsEntryListFiresFormdataAtTheForm() throws {
    let page = DocumentPage("bindings.html")
    try page.run("formdata-event.js")

    #expect(
      page.messages == [
        "kept,yes|added,by listener",
        "FormDataEvent true false true / kept,yes / nested:InvalidStateError / document:3",
        "2",
        "true true false [object FormDataEvent]",
        "TypeError TypeError TypeError",
      ]
    )
  }
}

import Testing

/// `input`, `textarea`, and `button`: their values and checkedness, kept apart from their
/// content attributes, and the form's `reset()`.
///
/// https://html.spec.whatwg.org/multipage/input.html#the-input-element
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#concept-fe-value
@MainActor
@Suite struct FormControlTests {
  @Test func controlsReadTheirValuesAndCheckednessFromTheirAttributes() throws {
    let page = DocumentPage("controls.html")
    try page.run("control-values.js")

    #expect(
      page.messages == [
        "true true true true",
        #"email "ann@example.com" "  ann@example.com ""#,
        #"number "" many"#,
        "true true on",
        "false true premium",
        #"t1 """#,
        #""Hello\nthere" true 11 textarea"#,
        "submit reset button n",
      ])
  }

  @Test func scriptsSetValuesAndCheckednessAndTheFormResetsThem() throws {
    let page = DocumentPage("controls.html")
    try page.run("control-changes.js")

    #expect(
      page.messages == [
        "bob@example.com x@example.com",
        "false true",
        "true false true",
        #""Bye\nnow" "Hello\nthere" t2"#,
        "none InvalidStateError",
        #""email=bob@example.com&count=12&plan=basic&token=t2&bio=Bye\nnow""#,
        "reset true true true",
        "bob@example.com false",
        "reset true true true",
        "x@example.com true false true",
        #""Hello\nthere" "" t2"#,
        "reset true true true",
        "x@example.com",
      ])
  }

  @Test func clickingACheckboxOrRadioButtonChecksItUnlessTheClickIsCanceled() throws {
    let page = DocumentPage("controls.html")
    try page.run("checkable-clicks.js")

    #expect(
      page.messages == [
        "false false false newsletter:input:true:true:false newsletter:change:true:true:false",
        "false true 0",
        "true false basic:input:true:true:true basic:change:true:true:true",
        "true 0",
        "true false 0",
        "true 0",
      ])
  }
}

import Testing

/// A form's indexed and named properties, its `elements`, and its reflected attributes.
///
/// https://html.spec.whatwg.org/multipage/forms.html#the-form-element
@MainActor
@Suite struct FormElementPropertyTests {
  @Test func aFormNamesItsControlsByIndexAndByName() throws {
    let page = DocumentPage("forms.html")
    try page.run("form-properties.js")
    let indices = #""0","1","2","3","4","5","6","7""#
    let names = #""user","username","password","color","logo","group","choice","submit","notes""#

    #expect(
      page.messages == [
        "8 8 user notes undefined true 0",
        "true true true img undefined true",
        "RadioNodeList 2 blue",
        "[\(indices)]",
        "[\(indices),\(names)] false true",
        #"post multipart/form-data multipart/form-data _blank sign-in true on """#,
        "red true false true",
      ])
  }

  @Test func aFormsNamedPropertiesOverrideItsBuiltInsButNotItsSetters() throws {
    let page = DocumentPage("forms.html")
    try page.run("form-override-builtins.js")

    #expect(
      page.messages == [
        "true none",
        "get",
        "TypeError TypeError TypeError TypeError TypeError true TypeError",
        "kept true true false",
        "true true undefined",
        "undefined undefined undefined",
        "[object HTMLFormControlsCollection] true RadioNodeList 2 undefined null textarea 7",
        "8 8 output textarea",
      ])
  }
}

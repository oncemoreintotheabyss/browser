import Testing

@MainActor
@Suite struct StructuredCloneTests {
  @Test func clonesWhatHTMLSerializesAndRefusesTheRest() throws {
    let page = DocumentPage("bindings.html")
    try page.run("structured-clone.js")

    #expect(
      page.messages == [
        "true true true [1,null,3] false true",
        "true 86400000 a+b giu 1 x,y true s",
        "true 4 true 2,3 3 true",
        "true out Error odd",
        "true AbortError gone true a.txt text/plain 5 2",
        "true DataCloneError 25",
        "true DataCloneError 25",
        "true DataCloneError 25",
        "true DataCloneError 25",
        "true DataCloneError 25",
      ]
    )
  }

  @Test func aTransferredBufferMovesToTheClone() throws {
    let page = DocumentPage("bindings.html")
    try page.run("structured-clone-transfer.js")

    #expect(
      page.messages == [
        "2,3 1 4 true 0",
        "DataCloneError TypeError DataCloneError DataCloneError",
      ]
    )
  }

  @Test func anotherWindowsPlatformObjectsCloneAsThisWindowsDo() throws {
    let timers = ManualTimers()
    let page = DocumentPage("bindings.html", timers: timers)
    try page.run("frame-structured-clone.js")
    timers.runAll()
    try page.run("message-channel-report.js")

    #expect(
      page.messages == [
        "DataCloneError DataCloneError DataCloneError DataCloneError | "
          + "true 3 text/css true a.txt 5 true 0 true AbortError gone"
      ])
  }
}

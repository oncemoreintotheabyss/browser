import Testing

@MainActor
@Suite struct FragmentNavigationTests {
  @Test func aTopLevelWindowNavigatesToAFragmentAndFiresHashChangeInATask() throws {
    let timers = ManualTimers()
    let page = DocumentPage(
      "bindings.html", timers: timers, urls: PageURLs(), url: "https://example.org/a.html?q")
    try page.run("location-fragment.js")
    timers.runAll()

    let url = "https://example.org/a.html?q"
    let fired = "hashchange HashChangeEvent true false"
    #expect(
      page.messages == [
        "\(url)#foo \(url)#foo 2",
        "\(url)#bar 3",
        "\(url)#bar 3",
        "\(url)#baz 3 null",
        "\(url)#qux 4",
        "NotSupportedError \(url)#qux",
        "\(fired) \(url) \(url)#foo \(url)#qux",
        "\(fired) \(url)#foo \(url)#bar \(url)#qux",
        "\(fired) \(url)#bar \(url)#baz \(url)#qux",
        "\(fired) \(url)#baz \(url)#qux \(url)#qux",
      ])
  }

  @Test func aHashChangeEventCarriesItsOldAndNewURLs() throws {
    let page = DocumentPage("bindings.html")
    try page.run("hash-change-event.js")

    #expect(
      page.messages == [
        "true [object HashChangeEvent] hashchange https://a.example/#x https://a.example/#y "
          + "\"\" \"\" false",
        "TypeError",
      ])
  }
}

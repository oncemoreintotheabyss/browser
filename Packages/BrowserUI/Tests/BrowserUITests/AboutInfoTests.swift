import Testing

@testable import BrowserUI

struct AboutInfoTests {
  @Test
  func `the name and version come from the bundle's info`() {
    let info = AboutInfo(infoDictionary: [
      "CFBundleName": "Browser",
      "CFBundleShortVersionString": "1.2",
      "CFBundleVersion": "34",
    ])

    #expect(info.name == "Browser")
    #expect(info.version == "Version 1.2 (34)")
  }

  @Test
  func `without a build number the version is the short version alone`() {
    let info = AboutInfo(infoDictionary: ["CFBundleShortVersionString": "1.2"])

    #expect(info.version == "Version 1.2")
  }

  @Test
  func `with nothing in the info the name is Browser and there is no version`() {
    let info = AboutInfo(infoDictionary: [:])

    #expect(info.name == "Browser")
    #expect(info.version == nil)
  }
}

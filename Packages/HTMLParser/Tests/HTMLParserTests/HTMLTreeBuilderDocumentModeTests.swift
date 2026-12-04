import HTMLParser
import Testing

/// The document mode the "initial" insertion mode decides from the DOCTYPE.
@Suite struct HTMLTreeBuilderDocumentModeTests {
  static func mode(of markup: String) throws -> HTMLDocumentMode {
    try TreeRecorder.record(HTMLTreeBuilder(markup)).documentMode
  }

  @Test(arguments: [
    "<!DOCTYPE html>",
    "<!doctype HTML>",
    "<!DOCTYPE html SYSTEM \"about:legacy-compat\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 4.01//EN\" \"http://www.w3.org/TR/html4/strict.dtd\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.0 Strict//EN\" \"x\">",
  ])
  func staysInNoQuirksMode(markup: String) throws {
    #expect(try Self.mode(of: markup) == .noQuirks)
  }

  @Test(arguments: [
    "",
    "<p>",
    "<!DOCTYPE>",
    "<!DOCTYPE potato>",
    "<!DOCTYPE html PUBLIC \"HTML\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 3.2 Final//EN\">",
    "<!DOCTYPE html PUBLIC \"-//w3c//dtd html 4.0 transitional//en\" \"x\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 4.01 Transitional//EN\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 4.01 Frameset//EN\" \"\">",
    "<!DOCTYPE html SYSTEM \"http://www.IBM.com/data/dtd/v11/ibmxhtml1-transitional.dtd\">",
  ])
  func switchesToQuirksMode(markup: String) throws {
    #expect(try Self.mode(of: markup) == .quirks)
  }

  @Test(arguments: [
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.0 Transitional//EN\" \"x\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.0 Frameset//EN\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 4.01 Transitional//EN\" \"x\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 4.01 Frameset//EN\" \"x\">",
  ])
  func switchesToLimitedQuirksMode(markup: String) throws {
    #expect(try Self.mode(of: markup) == .limitedQuirks)
  }

  @Test(arguments: [
    "",
    "<p>",
    "<!DOCTYPE potato>",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD HTML 3.2 Final//EN\">",
    "<!DOCTYPE html PUBLIC \"-//W3C//DTD XHTML 1.0 Transitional//EN\" \"x\">",
  ])
  func staysInNoQuirksModeInAnIframeSrcdocDocument(markup: String) throws {
    let builder = HTMLTreeBuilder(markup, isIframeSrcdoc: true)

    #expect(try TreeRecorder.record(builder).documentMode == .noQuirks)
  }

  @Test func reportsNoParseErrorForAMissingDoctypeInAnIframeSrcdocDocument() {
    var builder = HTMLTreeBuilder("<html><head></head><body></body></html>", isIframeSrcdoc: true)
    while builder.nextEvent() != nil {}

    #expect(builder.takeParseErrors().isEmpty)
  }

  @Test func keepsAParagraphOpenAtATableOnlyInQuirksMode() throws {
    let quirks = try TreeRecorder.record(HTMLTreeBuilder("<p><table>"))
    let noQuirks = try TreeRecorder.record(HTMLTreeBuilder("<!DOCTYPE html><p><table>"))

    #expect(HTML5LibTreeSerializer.serialize(quirks.root).contains("|       <table>"))
    #expect(HTML5LibTreeSerializer.serialize(noQuirks.root).contains("|     <table>"))
  }
}

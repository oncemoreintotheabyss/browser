/// Deciding a document's mode from its DOCTYPE token, as the "initial" insertion mode does
/// (https://html.spec.whatwg.org/multipage/parsing.html#the-initial-insertion-mode).
enum DoctypeQuirks {
  static func documentMode(for doctype: HTMLDoctype) -> HTMLDocumentMode {
    let publicIdentifier = doctype.publicIdentifier?.lowercasedASCII
    let systemIdentifier = doctype.systemIdentifier?.lowercasedASCII
    let hasSystemIdentifier = systemIdentifier.map { !$0.isEmpty } ?? false
    if doctype.forcesQuirks || doctype.name != "html" { return .quirks }
    if systemIdentifier == quirksSystemIdentifier { return .quirks }
    guard let publicIdentifier else { return .noQuirks }
    if quirksPublicIdentifiers.contains(publicIdentifier) { return .quirks }
    if quirksPublicIdentifierPrefixes.contains(where: publicIdentifier.hasPrefix) { return .quirks }
    let isHTML401 = html401PublicIdentifierPrefixes.contains(where: publicIdentifier.hasPrefix)
    if isHTML401 { return hasSystemIdentifier ? .limitedQuirks : .quirks }
    let isLimited = limitedQuirksPublicIdentifierPrefixes.contains(
      where: publicIdentifier.hasPrefix)
    return isLimited ? .limitedQuirks : .noQuirks
  }

  // Identifiers are compared ASCII case-insensitively, so these are all lowercase.

  static let quirksSystemIdentifier = "http://www.ibm.com/data/dtd/v11/ibmxhtml1-transitional.dtd"

  static let quirksPublicIdentifiers: Set<String> = [
    "-//w3o//dtd w3 html strict 3.0//en//",
    "-/w3c/dtd html 4.0 transitional/en",
    "html",
  ]

  /// Quirks without a system identifier, limited quirks with one.
  static let html401PublicIdentifierPrefixes = [
    "-//w3c//dtd html 4.01 frameset//",
    "-//w3c//dtd html 4.01 transitional//",
  ]

  static let limitedQuirksPublicIdentifierPrefixes = [
    "-//w3c//dtd xhtml 1.0 frameset//",
    "-//w3c//dtd xhtml 1.0 transitional//",
  ]

  static let quirksPublicIdentifierPrefixes = [
    "+//silmaril//dtd html pro v0r11 19970101//",
    "-//as//dtd html 3.0 aswedit + extensions//",
    "-//advasoft ltd//dtd html 3.0 aswedit + extensions//",
    "-//ietf//dtd html 2.0 level 1//",
    "-//ietf//dtd html 2.0 level 2//",
    "-//ietf//dtd html 2.0 strict level 1//",
    "-//ietf//dtd html 2.0 strict level 2//",
    "-//ietf//dtd html 2.0 strict//",
    "-//ietf//dtd html 2.0//",
    "-//ietf//dtd html 2.1e//",
    "-//ietf//dtd html 3.0//",
    "-//ietf//dtd html 3.2 final//",
    "-//ietf//dtd html 3.2//",
    "-//ietf//dtd html 3//",
    "-//ietf//dtd html level 0//",
    "-//ietf//dtd html level 1//",
    "-//ietf//dtd html level 2//",
    "-//ietf//dtd html level 3//",
    "-//ietf//dtd html strict level 0//",
    "-//ietf//dtd html strict level 1//",
    "-//ietf//dtd html strict level 2//",
    "-//ietf//dtd html strict level 3//",
    "-//ietf//dtd html strict//",
    "-//ietf//dtd html//",
    "-//metrius//dtd metrius presentational//",
    "-//microsoft//dtd internet explorer 2.0 html strict//",
    "-//microsoft//dtd internet explorer 2.0 html//",
    "-//microsoft//dtd internet explorer 2.0 tables//",
    "-//microsoft//dtd internet explorer 3.0 html strict//",
    "-//microsoft//dtd internet explorer 3.0 html//",
    "-//microsoft//dtd internet explorer 3.0 tables//",
    "-//netscape comm. corp.//dtd html//",
    "-//netscape comm. corp.//dtd strict html//",
    "-//o'reilly and associates//dtd html 2.0//",
    "-//o'reilly and associates//dtd html extended 1.0//",
    "-//o'reilly and associates//dtd html extended relaxed 1.0//",
    "-//sq//dtd html 2.0 hotmetal + extensions//",
    "-//softquad software//dtd hotmetal pro 6.0::19990601::extensions to html 4.0//",
    "-//softquad//dtd hotmetal pro 4.0::19971010::extensions to html 4.0//",
    "-//spyglass//dtd html 2.0 extended//",
    "-//sun microsystems corp.//dtd hotjava html//",
    "-//sun microsystems corp.//dtd hotjava strict html//",
    "-//w3c//dtd html 3 1995-03-24//",
    "-//w3c//dtd html 3.2 draft//",
    "-//w3c//dtd html 3.2 final//",
    "-//w3c//dtd html 3.2//",
    "-//w3c//dtd html 3.2s draft//",
    "-//w3c//dtd html 4.0 frameset//",
    "-//w3c//dtd html 4.0 transitional//",
    "-//w3c//dtd html experimental 19960712//",
    "-//w3c//dtd html experimental 970421//",
    "-//w3c//dtd w3 html//",
    "-//w3o//dtd w3 html 3.0//",
    "-//webtechs//dtd mozilla html 2.0//",
    "-//webtechs//dtd mozilla html//",
  ]
}

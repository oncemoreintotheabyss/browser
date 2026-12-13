import MIMESniffing

/// ORB's MIME type sets.
///
/// https://github.com/annevk/orb#new-mime-type-sets
extension MIMEType {
  /// A JavaScript MIME type, `text/css`, or `image/svg+xml`.
  var isOpaqueSafelisted: Bool {
    isJavaScript || essence == "text/css" || essence == "image/svg+xml"
  }

  /// An HTML, JSON, or XML MIME type.
  var isOpaqueBlocklisted: Bool { isHTML || isJSON || isXML }

  /// A type ORB blocks without looking at the body.
  var isOpaqueBlocklistedNeverSniffed: Bool {
    Self.opaqueBlocklistedNeverSniffedEssences.contains(essence)
  }

  private static let opaqueBlocklistedNeverSniffedEssences: Set<String> = [
    "application/dash+xml",
    "application/gzip",
    "application/msexcel",
    "application/mspowerpoint",
    "application/msword",
    "application/msword-template",
    "application/pdf",
    "application/vnd.apple.mpegurl",
    "application/vnd.ces-quickpoint",
    "application/vnd.ces-quicksheet",
    "application/vnd.ces-quickword",
    "application/vnd.ms-excel",
    "application/vnd.ms-excel.sheet.macroenabled.12",
    "application/vnd.ms-powerpoint",
    "application/vnd.ms-powerpoint.presentation.macroenabled.12",
    "application/vnd.ms-word",
    "application/vnd.ms-word.document.12",
    "application/vnd.ms-word.document.macroenabled.12",
    "application/vnd.msword",
    "application/vnd.openxmlformats-officedocument.presentationml.presentation",
    "application/vnd.openxmlformats-officedocument.presentationml.template",
    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    "application/vnd.openxmlformats-officedocument.spreadsheetml.template",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.template",
    "application/vnd.presentation-openxml",
    "application/vnd.presentation-openxmlm",
    "application/vnd.spreadsheet-openxml",
    "application/vnd.wordprocessing-openxml",
    "application/x-gzip",
    "application/x-protobuf",
    "application/x-protobuffer",
    "application/zip",
    "audio/mpegurl",
    "multipart/byteranges",
    "multipart/signed",
    "text/csv",
    "text/event-stream",
    "text/vtt",
  ]
}

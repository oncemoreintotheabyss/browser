/// The MIME type groups, which other standards use to decide how to handle a resource.
///
/// https://mimesniff.spec.whatwg.org/#mime-type-groups
extension MIMEType {
  /// https://mimesniff.spec.whatwg.org/#image-mime-type
  public var isImage: Bool { type == "image" }

  /// https://mimesniff.spec.whatwg.org/#audio-or-video-mime-type
  public var isAudioOrVideo: Bool {
    type == "audio" || type == "video" || essence == "application/ogg"
  }

  /// https://mimesniff.spec.whatwg.org/#font-mime-type
  public var isFont: Bool { type == "font" || Self.fontEssences.contains(essence) }

  /// https://mimesniff.spec.whatwg.org/#zip-based-mime-type
  public var isZIPBased: Bool { subtype.hasSuffix("+zip") || essence == "application/zip" }

  /// https://mimesniff.spec.whatwg.org/#archive-mime-type
  public var isArchive: Bool { Self.archiveEssences.contains(essence) }

  /// https://mimesniff.spec.whatwg.org/#xml-mime-type
  public var isXML: Bool {
    subtype.hasSuffix("+xml") || essence == "text/xml" || essence == "application/xml"
  }

  /// https://mimesniff.spec.whatwg.org/#html-mime-type
  public var isHTML: Bool { essence == "text/html" }

  /// https://mimesniff.spec.whatwg.org/#scriptable-mime-type
  public var isScriptable: Bool { isXML || isHTML || essence == "application/pdf" }

  /// https://mimesniff.spec.whatwg.org/#javascript-mime-type
  public var isJavaScript: Bool { Self.javaScriptEssences.contains(essence) }

  /// https://mimesniff.spec.whatwg.org/#json-mime-type
  public var isJSON: Bool {
    subtype.hasSuffix("+json") || essence == "application/json" || essence == "text/json"
  }

  /// Whether `string` is an ASCII case-insensitive match for a JavaScript MIME type's essence,
  /// as a `script` element's `type` attribute is checked.
  ///
  /// https://mimesniff.spec.whatwg.org/#javascript-mime-type-essence-match
  public static func isJavaScriptEssenceMatch(_ string: String) -> Bool {
    javaScriptEssences.contains(MIMETypeParser.asciiLowercased(string))
  }

  private static let fontEssences: Set<String> = [
    "application/font-cff",
    "application/font-otf",
    "application/font-sfnt",
    "application/font-ttf",
    "application/font-woff",
    "application/vnd.ms-fontobject",
    "application/vnd.ms-opentype",
  ]

  private static let archiveEssences: Set<String> = [
    "application/x-gzip",
    "application/x-rar-compressed",
    "application/zip",
  ]

  private static let javaScriptEssences: Set<String> = [
    "application/ecmascript",
    "application/javascript",
    "application/x-ecmascript",
    "application/x-javascript",
    "text/ecmascript",
    "text/javascript",
    "text/javascript1.0",
    "text/javascript1.1",
    "text/javascript1.2",
    "text/javascript1.3",
    "text/javascript1.4",
    "text/javascript1.5",
    "text/jscript",
    "text/livescript",
    "text/x-ecmascript",
    "text/x-javascript",
  ]
}

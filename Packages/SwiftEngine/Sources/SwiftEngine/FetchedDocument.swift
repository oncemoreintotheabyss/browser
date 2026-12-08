import DocumentLoader

/// A parsed document with the bytes it was parsed from, so that it can be parsed again with
/// its scripts running.
struct FetchedDocument: Sendable {
  var document: LoadedDocument
  var body: [UInt8]

  /// The text the loader parsed: the body decoded with the encoding loading settled on.
  var text: String { document.encoding.decode(body) }
}

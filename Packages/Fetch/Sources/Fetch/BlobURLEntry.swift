/// What a `blob:` URL resolved to when it was parsed: the blob's bytes and its type. The
/// environment it belongs to is the page's, which hands the entry over with the request.
///
/// https://w3c.github.io/FileAPI/#blob-url-entry
public struct BlobURLEntry: Sendable, Equatable {
  public var bytes: [UInt8]
  public var type: String

  public init(bytes: [UInt8], type: String) {
    self.bytes = bytes
    self.type = type
  }
}

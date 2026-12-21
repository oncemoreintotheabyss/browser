/// The blob a `blob:` URL named when the page parsed it, its blob URL entry's object, as a
/// request carries it to the page's fetcher: its bytes and its type.
///
/// https://w3c.github.io/FileAPI/#blob-url-entry
public struct ResourceBlob: Equatable, Sendable {
  public var bytes: [UInt8]
  public var type: String

  public init(bytes: [UInt8], type: String) {
    self.bytes = bytes
    self.type = type
  }
}

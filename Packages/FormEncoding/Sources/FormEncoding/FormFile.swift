/// A file in a form's entry list: what an `<input type=file>` contributes.
public struct FormFile: Sendable, Hashable {
  /// The file's name, without its folder.
  public var name: String

  /// Its MIME type, or empty when unknown.
  public var type: String

  public var bytes: [UInt8]

  public init(name: String, type: String, bytes: [UInt8]) {
    self.name = name
    self.type = type
    self.bytes = bytes
  }
}

/// Why Zstandard data could not be decoded.
public enum ZstandardError: Error, Sendable, Equatable {
  /// The data is not valid Zstandard; libzstd's description of what is wrong.
  case corrupt(String)
  /// The data ended inside a frame.
  case truncated
  /// A frame asks for a window larger than the decoder's limit.
  case windowTooLarge
}

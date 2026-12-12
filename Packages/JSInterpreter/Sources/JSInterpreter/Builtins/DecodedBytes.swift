/// What FromBase64 or FromHex decoded: the code units read, the bytes, and
/// whether the text was malformed (a SyntaxError, thrown after the bytes
/// are written).
struct DecodedBytes {
  var read = 0
  var bytes: [UInt8] = []
  var isMalformed = false
}

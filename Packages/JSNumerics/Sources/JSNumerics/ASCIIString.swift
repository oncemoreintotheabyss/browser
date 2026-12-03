/// The String made of the given ASCII characters.
func asciiString(_ characters: [UInt8]) -> String {
  var result = String.UnicodeScalarView()
  result.reserveCapacity(characters.count)
  for character in characters {
    result.append(Unicode.Scalar(character))
  }
  return String(result)
}

/// The character for a digit value below 36, from "0123456789abcdefghijklmnopqrstuvwxyz".
func digitCharacter(_ digit: UInt8) -> UInt8 {
  digit < 10 ? UInt8(ascii: "0") + digit : UInt8(ascii: "a") + digit - 10
}

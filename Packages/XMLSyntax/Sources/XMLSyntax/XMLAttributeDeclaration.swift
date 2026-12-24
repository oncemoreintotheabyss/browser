/// An attribute an attribute-list declaration declares
/// (https://www.w3.org/TR/xml/#attdecls), as far as a processor that does not validate uses
/// it: its type, for normalization, and its default.
struct XMLAttributeDeclaration: Equatable, Sendable {
  var name: String
  /// Whether its type is `CDATA`. Values of every other type have their spaces collapsed
  /// (https://www.w3.org/TR/xml/#AVNormalize).
  var isCDATA: Bool
  /// The default value, already normalized, when it has one (plain or `#FIXED`).
  var defaultValue: String?
}

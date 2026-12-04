/// The CSS `font-style` of a font request.
///
/// CoreText does not tell an italic face from an oblique one, so `italic`
/// and `oblique` both prefer any slanted face over an upright one. An
/// oblique angle is not carried: no face is slanted synthetically.
public enum FontStyle: Sendable, Hashable {
  case italic
  case normal
  case oblique
}

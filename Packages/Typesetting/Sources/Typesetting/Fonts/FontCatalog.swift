/// The fonts a ``FontResolver`` may choose from, by family.
///
/// This is the seam for web fonts: a catalog that also knows the faces
/// declared by `@font-face` rules can sit in front of the system's, and the
/// matching above it does not change.
protocol FontCatalog: Sendable {
  /// Every face of the family with this name, compared without regard to
  /// case, in a stable order. Empty when there is no such family.
  func faces(inFamily name: String) -> [FontFace]
}

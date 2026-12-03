/// The goal symbol of the syntactic grammar the source text is parsed with.
///
/// The only lexical difference is that HTML-like comments (`<!--` and `-->`, Annex B.1.1) exist in a
/// Script and not in a Module.
public enum JSSourceType: Sendable, Hashable, CaseIterable {
  case module
  case script
}

/// HTML's "convert to a list of name-value pairs": files become their names,
/// and newlines in names and values become CR LF.
///
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#converting-an-entry-list-to-a-list-of-name-value-pairs
enum NameValuePairs {
  static func of(_ entries: [FormEntry]) -> [(name: String, value: String)] {
    entries.map { entry in
      let value: String
      switch entry.value {
      case .string(let text): value = text
      case .file(let file): value = file.name
      }
      return (Newlines.normalized(entry.name), Newlines.normalized(value))
    }
  }
}

import JSRegExp

/// The compiled matchers of every RegExp object the runtime made, one per
/// distinct pattern and flags, so that RegExp objects made from the same
/// literal share one. A matcher is Swift data the heap cannot hold, so a
/// RegExp object's internal slots name its position here.
///
/// Matchers are never freed; a program that builds endless distinct
/// patterns grows the table. A weak table keyed by the objects is the fix
/// when that matters.
struct RegExpMatcherTable {
  private struct Key: Hashable {
    var source: [UInt16]
    var flags: JSRegExpFlags
  }

  private var matchers: [JSRegExpMatcher] = []
  private var positions: [Key: Int] = [:]

  /// The position of the matcher for `source` and `flags`, compiling it
  /// the first time.
  mutating func position(source: [UInt16], flags: JSRegExpFlags) throws(JSRegExpSyntaxError) -> Int
  {
    let key = Key(source: source, flags: flags)
    if let position = positions[key] { return position }
    let pattern = try JSRegExpPattern(source: source, flags: flags)
    matchers.append(JSRegExpMatcher(pattern: pattern))
    positions[key] = matchers.count - 1
    return matchers.count - 1
  }

  subscript(position: Int) -> JSRegExpMatcher {
    matchers[position]
  }
}

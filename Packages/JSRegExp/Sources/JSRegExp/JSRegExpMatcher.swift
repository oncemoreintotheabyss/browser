/// A compiled pattern that matches UTF-16 code units, with the semantics of ECMA-262 22.2.2.
///
/// Matching is backtracking over code units without `u` or `v`, and over code points with either.
/// Every index in and out is a UTF-16 code unit index.
public struct JSRegExpMatcher: Sendable {
  /// The step limit for a match a page asked for: JavaScriptCore's `matchLimit` (`Yarr.h`),
  /// 100 million. JavaScriptCore ends a search that reaches it as if nothing matched.
  public static let defaultStepLimit = 100_000_000

  public let pattern: JSRegExpPattern
  private let program: CompiledProgram

  public init(pattern: JSRegExpPattern) {
    self.pattern = pattern
    program = CompiledProgram(pattern: pattern)
  }

  /// The pattern's matcher (CompilePattern, 22.2.2.2): whether it matches starting exactly at
  /// `index`, and if so the captures.
  ///
  /// With `u` or `v`, an index between the two halves of a surrogate pair starts at the pair.
  ///
  /// - Parameter stepLimit: the most instructions the match may run, or nil for no limit.
  /// - Throws: `JSRegExpStepLimitExceeded` when the limit is reached.
  public func match(
    _ input: [UInt16], at index: Int, stepLimit: Int? = nil
  ) throws(JSRegExpStepLimitExceeded) -> JSRegExpMatch? {
    precondition((0...input.count).contains(index), "The index is outside the input.")
    var backtracker = Backtracker(program: program, input: input, stepLimit: stepLimit)
    return try backtracker.match(at: characterStart(index, in: input)).map(JSRegExpMatch.init)
  }

  /// The search of RegExpBuiltinExec (22.2.7.2): from `lastIndex` with `g` or `y` and from 0
  /// otherwise, try each position in turn (only the first with `y`) until the pattern matches.
  /// The whole match starts at the position it was tried from, as `index` does.
  ///
  /// The caller does what concerns the RegExp object: reading `lastIndex`, setting it to the
  /// match's end (with `g` or `y`) or to 0 when there is no match, and building the result.
  ///
  /// - Parameter stepLimit: the most instructions the whole search may run, or nil for no limit.
  /// - Throws: `JSRegExpStepLimitExceeded` when the limit is reached.
  public func exec(
    _ input: [UInt16], lastIndex: Int, stepLimit: Int? = nil
  ) throws(JSRegExpStepLimitExceeded) -> JSRegExpMatch? {
    let flags = pattern.flags
    let isSticky = flags.contains(.sticky)
    var index = isSticky || flags.contains(.global) ? max(lastIndex, 0) : 0
    var backtracker = Backtracker(program: program, input: input, stepLimit: stepLimit)
    while index <= input.count {
      if var captures = try backtracker.match(at: characterStart(index, in: input)) {
        let end = captures[0]?.upperBound ?? index
        captures[0] = min(index, end)..<end
        return JSRegExpMatch(captures: captures)
      }
      if isSticky { return nil }
      index = advanceStringIndex(index, in: input)
    }
    return nil
  }

  /// The capture of the group named `name` that participated in `match`, if any. Several groups
  /// may share a name; at most one of them can participate.
  public func range(ofGroupNamed name: String, in match: JSRegExpMatch) -> Range<Int>? {
    pattern.groupIndices(named: name).lazy.compactMap { match.captures[$0] }.first
  }

  /// With `u` or `v`, the index of the character that the code unit at `index` belongs to.
  private func characterStart(_ index: Int, in input: [UInt16]) -> Int {
    guard pattern.flags.isUnicodeMode, index > 0, index < input.count,
      (0xDC00...0xDFFF).contains(input[index]), (0xD800...0xDBFF).contains(input[index - 1])
    else { return index }
    return index - 1
  }

  /// AdvanceStringIndex (22.2.7.3).
  private func advanceStringIndex(_ index: Int, in input: [UInt16]) -> Int {
    guard pattern.flags.isUnicodeMode, index + 1 < input.count,
      (0xD800...0xDBFF).contains(input[index]), (0xDC00...0xDFFF).contains(input[index + 1])
    else { return index + 1 }
    return index + 2
  }
}

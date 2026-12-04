/// A parsed regular expression: its pattern tree and what a matcher needs to know about it.
///
/// Parsing follows ParsePattern (22.2.3.4, amended by B.1.2.9) and reports every early error of
/// 22.2.1.1 and B.1.2.1.
public struct JSRegExpPattern: Sendable, Hashable {
  /// The Pattern.
  public var root: JSRegExpNode

  /// The flags the pattern was parsed with.
  public var flags: JSRegExpFlags

  /// The number of capturing groups (CountLeftCapturingParensWithin).
  public var captureCount: Int

  /// The name of each capturing group, by number. Element 0 stands for the whole match and is nil.
  public var groupNames: [String?]

  /// Parses `source`, a String's UTF-16 code units, under `flags`.
  ///
  /// With `u` or `v` the code units are decoded to code points first (StringToCodePoints, which
  /// leaves a lone surrogate as it is); without either each code unit is one character
  /// (RegExpInitialize step 11).
  ///
  /// - Throws: a `JSRegExpSyntaxError` if the pattern is not valid under those flags.
  public init(source: some Collection<UInt16>, flags: JSRegExpFlags) throws(JSRegExpSyntaxError) {
    let characters =
      flags.isUnicodeMode ? Self.codePoints(of: source) : source.map { UInt32($0) }
    let scan = CaptureScan(
      characters: characters, isUnicodeSetsMode: flags.contains(.unicodeSets))
    var parser = JSRegExpParser(characters: characters, flags: flags, scan: scan)
    root = try parser.parsePattern()
    self.flags = flags
    captureCount = parser.captureCount
    var names = [String?](repeating: nil, count: parser.captureCount + 1)
    for (name, indices) in parser.namedGroups.indices {
      for index in indices { names[index] = name }
    }
    groupNames = names
  }

  /// The numbers of the groups named `name`, in order (GroupSpecifiersThatMatch).
  public func groupIndices(named name: String) -> [Int] {
    groupNames.indices.filter { groupNames[$0] == name }
  }

  /// StringToCodePoints: surrogate pairs become one code point; lone surrogates stay.
  private static func codePoints(of source: some Collection<UInt16>) -> [UInt32] {
    var result: [UInt32] = []
    result.reserveCapacity(source.count)
    var pendingLead: UInt32?
    for codeUnit in source.lazy.map(UInt32.init) {
      if let lead = pendingLead, (0xDC00...0xDFFF).contains(codeUnit) {
        result.append(0x10000 + ((lead - 0xD800) << 10) + (codeUnit - 0xDC00))
        pendingLead = nil
        continue
      }
      if let lead = pendingLead { result.append(lead) }
      pendingLead = (0xD800...0xDBFF).contains(codeUnit) ? codeUnit : nil
      if pendingLead == nil { result.append(codeUnit) }
    }
    if let lead = pendingLead { result.append(lead) }
    return result
  }
}

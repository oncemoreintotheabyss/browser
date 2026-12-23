import ConformanceRunner

/// Test files reported as skipped rather than run, each with why: they
/// run for minutes in a debug build, inside a built-in or the collector
/// where the step limit does not reach, or up to the step limit at a
/// crawl. Keyed by path relative to `test/`.
extension Test262 {
  static let skippedFiles: [String: SkipReason] = [
    "staging/sm/Date/dst-offset-caching-1-of-8.js": stepLimitCrawl,
    "staging/sm/Date/dst-offset-caching-2-of-8.js": stepLimitCrawl,
    "staging/sm/Date/dst-offset-caching-3-of-8.js": stepLimitCrawl,
    "staging/sm/Date/dst-offset-caching-4-of-8.js": stepLimitCrawl,
    "staging/sm/Date/dst-offset-caching-5-of-8.js": stepLimitCrawl,
    "staging/sm/Date/dst-offset-caching-6-of-8.js": stepLimitCrawl,
    "staging/sm/Date/dst-offset-caching-7-of-8.js": stepLimitCrawl,
    "staging/sm/Date/dst-offset-caching-8-of-8.js": stepLimitCrawl,
    "staging/sm/regress/regress-1507322-deep-weakmap.js":
      .other("runs for minutes: ephemeron marking is quadratic (#2416)"),
    "staging/sm/regress/regress-610026.js":
      .other("runs for minutes: a script of 2^21 empty blocks (#2418)"),
  ]

  private static let stepLimitCrawl = SkipReason.other(
    "runs for most of a minute, then past the step limit (#2419)")
}

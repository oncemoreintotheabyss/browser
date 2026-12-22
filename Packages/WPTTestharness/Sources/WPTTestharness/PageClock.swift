/// The clock a page reads, kept with its virtual timers: `Date.now()`, and `performance.now()`,
/// which reads it, give the wall clock plus the time the timers have skipped, so a page that
/// waits for the clock to pass a time sees it pass when its timers say it has.
enum PageClock {
  /// Run before the page's scripts: wraps `Date.now()`, and leaves a setter for the skipped
  /// time under a registered symbol no page uses.
  static let install = """
    (() => {
      "use strict";
      const wallClockNow = Date.now;
      let skipped = 0;
      Object.defineProperty(Date, "now", {
        value: { now() { return wallClockNow() + skipped; } }.now,
        writable: true,
        configurable: true
      });
      Object.defineProperty(globalThis, Symbol.for("WPTTestharness skipped time"), {
        value: milliseconds => { skipped = milliseconds; }
      });
    })();
    """

  /// Tells the page the timers have skipped `milliseconds` since it started.
  static func skip(to milliseconds: Int) -> String {
    "globalThis[Symbol.for(\"WPTTestharness skipped time\")](\(milliseconds));"
  }
}

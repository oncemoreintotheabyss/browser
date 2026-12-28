/// The clock a page reads, kept with its virtual timers: `Date.now()`, and `performance.now()`,
/// which reads it, give the wall clock plus the time the timers have skipped (less the time
/// spent waiting for the network: `PageClockOffset`), so a page that waits for the clock to
/// pass a time sees it pass when its timers say it has.
enum PageClock {
  /// Run before the page's scripts: wraps `Date.now()`, and the `Date` constructor called with
  /// no arguments or as a function, keeping its prototype, statics, `name`, and `length`; and
  /// leaves setters for the skipped time and for a test's wall clock under registered symbols
  /// no page uses.
  static let install = """
    (() => {
      "use strict";
      const WallClockDate = Date;
      let wallClockNow = Date.now;
      let skipped = 0;
      const now = { now() { return wallClockNow() + skipped; } }.now;
      const PageDate = function Date(...values) {
        if (new.target === undefined) return new WallClockDate(now()).toString();
        return Reflect.construct(WallClockDate, values.length ? values : [now()], new.target);
      };
      Object.defineProperty(PageDate, "length", { value: 7, configurable: true });
      Object.defineProperty(PageDate, "prototype", { value: WallClockDate.prototype });
      Object.defineProperty(WallClockDate.prototype, "constructor", {
        value: PageDate, writable: true, configurable: true
      });
      for (const name of ["parse", "UTC"]) {
        Object.defineProperty(PageDate, name, {
          value: WallClockDate[name], writable: true, configurable: true
        });
      }
      Object.defineProperty(PageDate, "now", { value: now, writable: true, configurable: true });
      Object.defineProperty(globalThis, "Date", {
        value: PageDate, writable: true, configurable: true
      });
      Object.defineProperty(globalThis, Symbol.for("WPTTestharness skipped time"), {
        value: milliseconds => { skipped = milliseconds; }
      });
      Object.defineProperty(globalThis, Symbol.for("WPTTestharness wall clock"), {
        value: milliseconds => { wallClockNow = () => milliseconds; }
      });
    })();
    """

  /// Tells the page the timers have skipped `milliseconds` since it started.
  static func skip(to milliseconds: Int) -> String {
    "globalThis[Symbol.for(\"WPTTestharness skipped time\")](\(milliseconds));"
  }

  /// Sets the wall clock the page reads to `milliseconds` since 1970, where it stays until set
  /// again: for a run given a `PageWallClock`.
  static func setWallClock(to milliseconds: Int) -> String {
    "globalThis[Symbol.for(\"WPTTestharness wall clock\")](\(milliseconds));"
  }
}

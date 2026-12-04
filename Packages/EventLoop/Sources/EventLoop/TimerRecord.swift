/// An entry of a window's map of setTimeout and setInterval IDs
/// (https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#map-of-settimeout-and-setinterval-ids),
/// with what the timer's task needs: the standard keeps the handler, timeout,
/// and repeat flag in the task's closure instead.
struct TimerRecord<Callback> {
  /// The unique internal value the timer's current wait returned.
  var uniqueHandle: TimeoutKey

  let handler: Callback

  /// The timeout after the timer initialization steps clamped it.
  let timeout: Int

  let repeats: Bool
}

/// When each frame of an animated image is shown, as plain data a compositor
/// can drive: it asks which frame belongs to a moment and draws that one.
public struct AnimationTimeline: Sendable, Hashable {
  /// How many times the frames play.
  public enum Repetition: Sendable, Hashable {
    case forever
    /// At least 1.
    case times(Int)
  }

  /// How long each frame shows, after the minimum-delay rule.
  public let frameDurations: [Duration]
  public let repetition: Repetition

  /// Frames shown for 10 milliseconds or less show for this long instead.
  public static let shortDelayReplacement = Duration.milliseconds(100)

  /// - Parameter frameDurations: the delays the file gives, at least one.
  ///   Each of 10 milliseconds or less becomes `shortDelayReplacement`.
  public init(frameDurations: [Duration], repetition: Repetition) {
    precondition(!frameDurations.isEmpty, "a timeline has at least one frame")
    self.frameDurations = frameDurations.map { duration in
      duration < .milliseconds(11) ? Self.shortDelayReplacement : duration
    }
    self.repetition = repetition
  }

  /// One pass through every frame.
  public var cycleDuration: Duration { frameDurations.reduce(.zero, +) }

  /// Whether the animation has stopped by `elapsed` after it started.
  public func isFinished(at elapsed: Duration) -> Bool {
    guard case .times(let count) = repetition else { return false }
    return elapsed >= cycleDuration * count
  }

  /// The frame to show `elapsed` after the animation started: the last
  /// frame once it has finished.
  public func frameIndex(at elapsed: Duration) -> Int {
    if isFinished(at: elapsed) {
      return frameDurations.count - 1
    }
    guard elapsed > .zero else { return 0 }
    var remaining = elapsed - cycleDuration * Int(elapsed / cycleDuration)
    for (index, duration) in frameDurations.enumerated() {
      if remaining < duration {
        return index
      }
      remaining -= duration
    }
    return frameDurations.count - 1
  }
}

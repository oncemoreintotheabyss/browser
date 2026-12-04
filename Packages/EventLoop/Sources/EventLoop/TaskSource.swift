/// A task source: what groups and serializes related tasks
/// (https://html.spec.whatwg.org/multipage/webappapis.html#task-source).
///
/// Each task source has its own task queue. The standard's generic task
/// sources and the ones this package uses are here; other specifications'
/// sources can be made with ``init(_:)``.
public struct TaskSource: Hashable, Sendable, CustomStringConvertible {
  /// The source's name, as the specification that defines it writes it.
  public let name: String

  public init(_ name: String) {
    self.name = name
  }

  public var description: String { name }

  /// https://html.spec.whatwg.org/multipage/webappapis.html#dom-manipulation-task-source
  public static let domManipulation = TaskSource("DOM manipulation")

  /// The task source HostEnqueueTimeoutJob queues on
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#hostenqueuetimeoutjob).
  public static let javaScriptEngine = TaskSource("JavaScript engine")

  /// The source of microtasks; a task is only ever queued on it when a
  /// microtask spins the event loop.
  public static let microtask = TaskSource("microtask")

  /// https://html.spec.whatwg.org/multipage/webappapis.html#navigation-and-traversal-task-source
  public static let navigationAndTraversal = TaskSource("navigation and traversal")

  /// https://html.spec.whatwg.org/multipage/webappapis.html#networking-task-source
  public static let networking = TaskSource("networking")

  /// https://html.spec.whatwg.org/multipage/web-messaging.html#posted-message-task-source
  public static let postedMessage = TaskSource("posted message")

  /// https://html.spec.whatwg.org/multipage/webappapis.html#rendering-task-source
  public static let rendering = TaskSource("rendering")

  /// https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#timer-task-source
  public static let timer = TaskSource("timer")

  /// https://html.spec.whatwg.org/multipage/webappapis.html#user-interaction-task-source
  public static let userInteraction = TaskSource("user interaction")
}

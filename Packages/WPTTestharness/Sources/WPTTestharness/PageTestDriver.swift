import Foundation

/// The page's `test_driver` commands, sent to the driver the page's caller gives: as with
/// ``PageCookies``, each answer is held until the page's run hands it to the realm as a task,
/// a script that settles the command's promise.
@MainActor
final class PageTestDriver {
  private let driver: any TestDriving
  private let url: String
  private var pending = 0
  private var answers: [String] = []
  private var waiting: CheckedContinuation<Void, Never>?

  /// `url` is the page's, the browsing context every command drives.
  init(driver: any TestDriving, url: String) {
    self.driver = driver
    self.url = url
  }

  /// Whether a command is waiting for its answer, or an answer for its task.
  var isBusy: Bool { pending > 0 || !answers.isEmpty }

  /// Sends `command` to the driver.
  func perform(_ command: TestDriverCommand) {
    let answer = held(id: command.id)
    switch command.command {
    case "delete_all_cookies":
      driver.deleteAllCookies(for: url) { answer(.value("null")) }
    case "get_all_cookies":
      driver.allCookies(for: url) { answer(.value(Self.json($0))) }
    case "get_named_cookie":
      driver.allCookies(for: url) { cookies in
        let cookie = cookies.first { $0.name == command.name }
        answer(.value(cookie.map(Self.json) ?? "null"))
      }
    default:
      answer(.rejection("\(command.command)() is not done by this test runner"))
    }
  }

  /// The script that settles the oldest answer's promise, waiting for one first when none
  /// has come.
  func nextAnswer() async -> String? {
    if answers.isEmpty, pending > 0 {
      await withCheckedContinuation { waiting = $0 }
    }
    guard !answers.isEmpty else { return nil }
    return answers.removeFirst()
  }

  /// What a command settles with: a value, as JSON text, or the message it rejects with.
  private enum Answer {
    case value(String)
    case rejection(String)
  }

  /// A completion for command `id`, counted as pending until it is called, which holds the
  /// script that settles the command's promise for its task.
  private func held(id: Int) -> @MainActor (Answer) -> Void {
    pending += 1
    return { [weak self] answer in
      guard let self else { return }
      pending -= 1
      answers.append(Self.settling(id: id, with: answer))
      waiting?.resume()
      waiting = nil
    }
  }

  private static func settling(id: Int, with answer: Answer) -> String {
    switch answer {
    case .value(let value): "__testharnessTestDriverAnswer(\(id), \(value), null);"
    case .rejection(let message): "__testharnessTestDriverAnswer(\(id), null, \(json(message)));"
    }
  }

  private static func json(_ value: some Encodable) -> String {
    guard let data = try? JSONEncoder().encode(value) else { return "null" }
    return String(decoding: data, as: UTF8.self)
  }
}

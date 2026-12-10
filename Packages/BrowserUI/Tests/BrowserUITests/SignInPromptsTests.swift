import Testing

@testable import BrowserUI

/// Sign-ins a proxy asks for wait in line, one shown at a time, each
/// answered or cancelled by the user.
@MainActor
@Suite struct SignInPromptsTests {
  static let office = SignInRequest(host: "proxy.test", port: 3128, realm: "Office", userName: "")
  static let lab = SignInRequest(host: "lab.test", port: 8080, realm: nil, userName: "alice")
  static let alice = SignInAnswer(userName: "alice", password: "secret", save: true)

  @Test func askingShowsTheRequestAndWaitsForTheAnswer() async {
    let prompts = SignInPrompts()

    let answer = Task { await prompts.ask(Self.office) }
    #expect(await eventually { prompts.current == Self.office })
    prompts.answer(Self.alice)

    #expect(await answer.value == Self.alice)
    #expect(prompts.current == nil)
  }

  @Test func cancellingAnswersNothing() async {
    let prompts = SignInPrompts()

    let answer = Task { await prompts.ask(Self.office) }
    #expect(await eventually { prompts.current != nil })
    prompts.answer(nil)

    #expect(await answer.value == nil)
  }

  @Test func aSecondRequestWaitsUntilTheFirstIsAnswered() async {
    let prompts = SignInPrompts()
    let first = Task { await prompts.ask(Self.office) }
    #expect(await eventually { prompts.current == Self.office })

    let second = Task { await prompts.ask(Self.lab) }
    #expect(await eventually { prompts.waitingCount == 1 })
    #expect(prompts.current == Self.office)
    prompts.answer(nil)
    #expect(await eventually { prompts.current == Self.lab })
    prompts.answer(Self.alice)

    #expect(await first.value == nil)
    #expect(await second.value == Self.alice)
  }
}

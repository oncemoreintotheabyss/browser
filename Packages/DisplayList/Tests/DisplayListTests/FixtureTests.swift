import DisplayList
import Foundation
import Testing

/// What must hold for every fixture other packages build against.
@Suite struct FixtureTests {
  @Test(arguments: Fixture.allCases)
  func decodes(fixture: Fixture) throws {
    let displayList = try fixture.displayList()

    #expect(!displayList.commands.isEmpty)
  }

  @Test(arguments: Fixture.allCases)
  func survivesEncodingAndDecoding(fixture: Fixture) throws {
    let displayList = try fixture.displayList()

    let encoded = try JSONEncoder().encode(displayList)
    let decoded = try JSONDecoder().decode(DisplayList.self, from: encoded)

    #expect(decoded == displayList)
  }

  @Test(arguments: Fixture.allCases)
  func closesEveryPushWithItsOwnPop(fixture: Fixture) throws {
    var open: [Command] = []

    for command in try fixture.displayList().commands {
      switch command {
      case .pushClip, .pushGlyphClip, .pushRoundedClip: open.append(.popClip)
      case .pushOpacity: open.append(.popOpacity)
      case .pushTransform: open.append(.popTransform)
      case .popClip, .popOpacity, .popTransform: #expect(open.popLast() == command)
      default: break
      }
    }

    #expect(open.isEmpty)
  }

  @Test func everyFixtureFileIsListed() throws {
    let files = try FileManager.default.contentsOfDirectory(atPath: Fixture.folder.path())
    let names = files.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }

    #expect(names.sorted() == Fixture.allCases.map(\.rawValue).sorted())
  }
}

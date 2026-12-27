import Foundation
import Testing

@testable import ConformanceRunner

struct WebrefInterfaceTests {
  static let interfaces = Result { try WebrefTests.webref.interfaces(exposedOn: "Window") }

  func interface(_ name: String) throws -> WebrefInterface? {
    try Self.interfaces.get().first { $0.name == name }
  }

  @Test func listsTheInterfacesAndNamespacesExposedOnAGlobal() throws {
    let names = try Self.interfaces.get().map(\.name)
    #expect(names == ["AbortSignal", "Element", "Node", "Window", "console"])
  }

  @Test func givesEachItsKindAndSpec() throws {
    #expect(try interface("console")?.kind == "namespace")
    #expect(try interface("console")?.spec == "html")
    #expect(try interface("Node")?.kind == "interface")
    #expect(try interface("Node")?.spec == "dom")
  }

  @Test func listsEachNamedMemberOnceWithItsKind() throws {
    #expect(
      try interface("Node")?.members == [
        WebrefMember(name: "ELEMENT_NODE", kind: "const", isStatic: false, spec: "dom"),
        WebrefMember(name: "appendChild", kind: "operation", isStatic: false, spec: "dom"),
        WebrefMember(name: "nodeName", kind: "attribute", isStatic: false, spec: "dom"),
      ])
  }

  @Test func marksStaticMembers() throws {
    #expect(
      try interface("AbortSignal")?.members == [
        WebrefMember(name: "abort", kind: "operation", isStatic: true, spec: "dom"),
        WebrefMember(name: "aborted", kind: "attribute", isStatic: false, spec: "dom"),
      ])
  }

  @Test func addsTheMembersOfPartialsAndIncludedMixinsWithTheSpecsThatDefineThem() throws {
    #expect(
      try interface("Element")?.members == [
        WebrefMember(name: "append", kind: "operation", isStatic: false, spec: "dom"),
        WebrefMember(name: "id", kind: "attribute", isStatic: false, spec: "dom"),
        WebrefMember(name: "innerHTML", kind: "attribute", isStatic: false, spec: "html"),
        WebrefMember(name: "moveBefore", kind: "operation", isStatic: false, spec: "html"),
      ])
  }

  @Test func leavesOutMembersExposedElsewhere() throws {
    #expect(try interface("Window")?.members.map(\.name) == ["document"])
  }

  @Test func listsWhatIsExposedOnAnotherGlobal() throws {
    let names = try WebrefTests.webref.interfaces(exposedOn: "Worker").map(\.name)
    #expect(names == ["AbortSignal", "WorkerOnly", "console"])
  }
}

import DisplayList
import Testing

@Suite struct DisplayListTests {
  let fill = Command.fillRectangle(
    rectangle: Rectangle(left: 0, top: 0, width: 10, height: 10),
    color: .black
  )

  @Test func startsEmpty() {
    #expect(DisplayList().commands.isEmpty)
  }

  @Test func appendsInOrder() {
    var displayList = DisplayList()

    displayList.append(.pushOpacity(opacity: 0.5))
    displayList.append(contentsOf: [fill, .popOpacity])

    #expect(displayList.commands == [.pushOpacity(opacity: 0.5), fill, .popOpacity])
  }

  @Test func reservesRoomForCommands() {
    var displayList = DisplayList()

    displayList.reserveCapacity(1000)

    #expect(displayList.commands.capacity >= 1000)
  }

  /// A list is built with many appends, so a command must stay small: the
  /// bulky payloads (borders, rounded rectangles) are stored out of line.
  @Test func commandsAreSmall() {
    #expect(MemoryLayout<Command>.stride <= 80)
  }

  @Test func uniformRadiusRoundsEveryCorner() {
    let rectangle = Rectangle(left: 0, top: 0, width: 10, height: 10)
    let corner = Size(width: 3, height: 3)

    let rounded = RoundedRectangle(rectangle: rectangle, radius: 3)

    #expect(rounded.topLeft == corner)
    #expect(rounded.topRight == corner)
    #expect(rounded.bottomRight == corner)
    #expect(rounded.bottomLeft == corner)
  }

  @Test func uniformBorderRepeatsItsEdge() {
    let outline = RoundedRectangle(rectangle: Rectangle(left: 0, top: 0, width: 10, height: 10))
    let edge = BorderEdge(width: 2, color: .black)

    let border = Border(outline: outline, edge: edge)

    #expect([border.top, border.right, border.bottom, border.left] == [edge, edge, edge, edge])
  }
}

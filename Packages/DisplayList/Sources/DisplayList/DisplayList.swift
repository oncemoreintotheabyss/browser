/// An ordered list of drawing commands: what Paint produces and what a
/// rasterizer consumes.
///
/// Commands are drawn in order, each over the ones before it. The list says
/// nothing about the size of the surface it is drawn onto; whoever draws it
/// chooses that.
///
/// Build one by appending. Appending is amortized constant time, and
/// ``reserveCapacity(_:)`` avoids regrowth when the count is known.
public struct DisplayList: Sendable, Hashable, Codable {
  /// The commands, first drawn first.
  public var commands: [Command]

  /// Creates a display list. Empty unless given commands.
  public init(commands: [Command] = []) {
    self.commands = commands
  }

  /// Adds a command after every command already in the list.
  public mutating func append(_ command: Command) {
    commands.append(command)
  }

  /// Adds commands, in order, after every command already in the list.
  public mutating func append(contentsOf newCommands: some Sequence<Command>) {
    commands.append(contentsOf: newCommands)
  }

  /// Makes room for at least this many commands in total.
  public mutating func reserveCapacity(_ minimumCapacity: Int) {
    commands.reserveCapacity(minimumCapacity)
  }
}

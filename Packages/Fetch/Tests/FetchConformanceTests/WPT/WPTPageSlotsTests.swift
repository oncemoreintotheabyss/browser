import Testing

/// A page run again takes every slot, and pages that ask after it wait behind it (#3054).
@Suite struct WPTPageSlotsTests {
  /// The order in which waiting pages got their slots.
  actor Log {
    var entries: [String] = []

    func append(_ entry: String) {
      entries.append(entry)
    }
  }

  @Test func takeAllWaitsForEverySlotAndGoesFirst() async {
    let slots = WPTPageSlots(count: 2)
    let log = Log()
    await slots.take()
    let alone = Task {
      await slots.takeAll()
      await log.append("alone")
      await slots.giveAll()
    }
    while await slots.waitingCount < 1 { await Task.yield() }
    let later = Task {
      await slots.take()
      await log.append("later")
      await slots.give()
    }
    while await slots.waitingCount < 2 { await Task.yield() }
    #expect(await log.entries.isEmpty)

    await slots.give()
    await alone.value
    await later.value

    #expect(await log.entries == ["alone", "later"])
  }
}

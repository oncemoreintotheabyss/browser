import DOM
import Style
import Testing

/// The computed values of CSS Speech 1's properties, which `ComputedStyle` does not
/// carry, from `StyledDocument.ownPropertyValue(_:of:)` on `Documents/speech.html`.
struct SpeechComputedValueTests {
  private func value(_ name: String, ofID id: String) throws -> String? {
    let (dom, styled) = try DocumentFixtureTests.style("Documents/speech.html")
    let element = try #require(
      styled.nodes.first { dom.attribute(localName: "id", namespace: nil, of: $0) == id })
    return styled.ownPropertyValue(name, of: element)
  }

  @Test func initialValues() throws {
    #expect(try value("speak", ofID: "plain") == "auto")
    #expect(try value("speak-as", ofID: "plain") == "normal")
    #expect(try value("voice-balance", ofID: "plain") == "0")
    #expect(try value("voice-duration", ofID: "plain") == "auto")
    #expect(try value("voice-family", ofID: "plain") == "neutral")
    #expect(try value("voice-pitch", ofID: "plain") == "medium")
    #expect(try value("voice-range", ofID: "plain") == "medium")
    #expect(try value("voice-rate", ofID: "plain") == "normal")
    #expect(try value("voice-stress", ofID: "plain") == "normal")
    #expect(try value("voice-volume", ofID: "plain") == "medium")
    #expect(try value("pause-before", ofID: "plain") == "none")
    #expect(try value("rest-after", ofID: "plain") == "none")
    #expect(try value("cue-before", ofID: "plain") == "none")
  }

  @Test func keywordsAndTimesInSeconds() throws {
    #expect(try value("speak", ofID: "spoken") == "never")
    #expect(try value("speak-as", ofID: "spoken") == "spell-out digits")
    #expect(try value("voice-duration", ofID: "spoken") == "1.5s")
    #expect(try value("voice-stress", ofID: "spoken") == "strong")
    #expect(try value("pause-before", ofID: "spoken") == "0.25s")
    #expect(try value("pause-after", ofID: "spoken") == "strong")
    #expect(try value("rest-after", ofID: "spoken") == "x-weak")
  }

  @Test func valuesKeptAsWritten() throws {
    let family = try value("voice-family", ofID: "spoken")
    let volume = try value("voice-volume", ofID: "spoken")
    let cue = try value("cue-before", ofID: "spoken")
    #expect(family == #""Ava", young female 2"#)
    #expect(volume == "loud -3dB")
    #expect(cue == "url(ding.wav) 2dB")
  }

  @Test func voiceBalanceIsANumberFromMinusToPlusOneHundred() throws {
    #expect(try value("voice-balance", ofID: "spoken") == "-100")
    #expect(try value("voice-balance", ofID: "leftwards") == "-100")
    #expect(try value("voice-balance", ofID: "rightwards") == "-80")
    #expect(try value("voice-balance", ofID: "clamped") == "100")
  }

  @Test func inheritedPropertiesInheritAndOthersDoNot() throws {
    #expect(try value("speak", ofID: "child") == "never")
    #expect(try value("voice-family", ofID: "child") == #""Ava", young female 2"#)
    #expect(try value("voice-duration", ofID: "child") == "auto")
    #expect(try value("pause-before", ofID: "child") == "none")
    #expect(try value("pause-before", ofID: "leftwards") == "0.25s")
  }

  @Test func initialAndUnset() throws {
    #expect(try value("speak", ofID: "reset") == "auto")
    #expect(try value("voice-balance", ofID: "reset") == "-100")
  }
}

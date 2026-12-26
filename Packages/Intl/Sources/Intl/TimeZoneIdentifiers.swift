/// The IANA time zone identifiers ECMA-402 makes available: each zone's
/// primary identifier and the names that are Links to it, from CLDR's
/// BCP 47 time zone data in `time-zone-identifiers.txt`.
///
/// ECMA-402 section 6.5: <https://tc39.es/ecma402/#sec-use-of-iana-time-zone-database>
public enum TimeZoneIdentifiers {
  /// An available named time zone identifier, as
  /// GetAvailableNamedTimeZoneIdentifier returns it: the name in the
  /// database's case and the primary identifier of its zone.
  public struct AvailableTimeZone: Equatable, Sendable {
    public let identifier: String
    public let primaryIdentifier: String
  }

  /// GetAvailableNamedTimeZoneIdentifier: the available time zone a name
  /// names, matched whatever its case, or nil when it names none.
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-getavailablenamedtimezoneidentifier>
  public static func available(_ name: String) -> AvailableTimeZone? {
    byLowercasedName[name.lowercased()]
  }

  /// AvailablePrimaryTimeZoneIdentifiers, sorted.
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-availableprimarytimezoneidentifiers>
  public static let primaryIdentifiers: [String] = records.compactMap(\.first).sorted()

  private static let records = LocaleDataResource.records(named: "time-zone-identifiers")

  private static let byLowercasedName: [String: AvailableTimeZone] = {
    var zones: [String: AvailableTimeZone] = [:]
    for record in records {
      guard let primary = record.first else { continue }
      for name in record {
        zones[name.lowercased()] = AvailableTimeZone(identifier: name, primaryIdentifier: primary)
      }
    }
    return zones
  }()
}

/// Whether uppercase or lowercase sorts first: Intl.Collator's `caseFirst`
/// option and the `kf` Unicode extension key.
public enum CollatorCaseFirst: String, Hashable, Sendable, CaseIterable {
  case `false`
  case lower
  case upper
}

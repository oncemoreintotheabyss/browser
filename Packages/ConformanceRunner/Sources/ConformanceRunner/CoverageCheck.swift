import Foundation
import Testing

/// Holds what a package implements to an upstream list of what exists, such as webref's CSS
/// properties: every feature upstream defines is implemented, or is listed in its module's gap
/// list with an issue or a support decision.
///
/// The gap lists are `Tests/CoverageGaps/<name>/<module>.txt`, one `CoverageGap` per line. A
/// check fails on a feature neither implemented nor listed, so a gap cannot go quiet; on a
/// listed feature that is implemented, or that upstream does not define in that module; on a
/// feature listed twice; and on an entry naming neither an issue nor a decision that exists.
///
/// `CONFORMANCE_RATCHET=tighten` drops the entries that no longer belong: implemented, gone
/// from upstream, or repeated. `CONFORMANCE_RATCHET=record` also moves entries to their
/// module's list and adds every unlisted gap with no reference, for someone to fill in.
public struct CoverageCheck: Sendable {
  /// The check's name, which names its folder of gap lists.
  public var name: String
  /// Every feature upstream defines, with its module.
  public var upstream: [CoverageFeature]
  /// The IDs of the features the package implements. Those upstream does not define are
  /// ignored.
  public var implemented: Set<String>
  public var folders: PackageFolders
  public var environment: RatchetEnvironment

  public init(
    name: String, upstream: [CoverageFeature], implemented: Set<String>,
    folders: PackageFolders, environment: RatchetEnvironment = .current
  ) {
    self.name = name
    self.upstream = upstream
    self.implemented = implemented
    self.folders = folders
    self.environment = environment
  }

  /// A check for the package this source file is in.
  public init(
    name: String, upstream: [CoverageFeature], implemented: Set<String>,
    filePath: StaticString = #filePath
  ) {
    self.init(
      name: name, upstream: upstream, implemented: implemented,
      folders: PackageFolders(containing: filePath))
  }

  /// Records a Swift Testing issue for each problem.
  public func check(sourceLocation: SourceLocation = #_sourceLocation) throws {
    for problem in try problems() {
      Issue.record("\(problem)", sourceLocation: sourceLocation)
    }
  }

  /// What is wrong, after rewriting the lists when recording or tightening: each list's
  /// problems in the order of its lines, by module, then the gaps no list names.
  public func problems() throws -> [CoverageProblem] {
    if environment.mode != .check {
      try rewrite()
    }
    var listed = Set<String>()
    var problems: [CoverageProblem] = []
    for (module, gaps) in try lists.read() {
      for gap in gaps {
        let isFirst = listed.insert(gap.feature).inserted
        if let problem = problem(of: gap, in: module, isFirst: isFirst) {
          problems.append(problem)
        }
      }
    }
    for feature in unimplemented where !listed.contains(feature.id) {
      problems.append(.unlisted(feature: feature.id, list: list(of: feature.module)))
    }
    return problems
  }

  private var lists: CoverageGapList {
    CoverageGapList(folder: folders.coverageGaps.appending(path: name, directoryHint: .isDirectory))
  }

  /// Each upstream feature's module, the first given where a feature is given twice.
  private var modules: [String: String] {
    Dictionary(upstream.map { ($0.id, $0.module) }) { first, _ in first }
  }

  /// The upstream features not implemented, each once, in upstream's order.
  private var unimplemented: [CoverageFeature] {
    var seen = Set<String>()
    return upstream.filter { !implemented.contains($0.id) && seen.insert($0.id).inserted }
  }

  private func list(of module: String) -> String {
    "\(name)/\(module).txt"
  }

  private func problem(of gap: CoverageGap, in module: String, isFirst: Bool) -> CoverageProblem? {
    let list = list(of: module)
    guard isFirst else { return .listedTwice(feature: gap.feature, list: list) }
    guard let upstreamModule = modules[gap.feature] else {
      return .notUpstream(feature: gap.feature, list: list)
    }
    guard upstreamModule == module else {
      return .misfiled(feature: gap.feature, list: list, module: upstreamModule)
    }
    guard !implemented.contains(gap.feature) else {
      return .implemented(feature: gap.feature, list: list)
    }
    switch gap.reference {
    case nil:
      return .withoutReference(feature: gap.feature, list: list)
    case .decision(let path) where !decisionExists(path):
      return .missingDecision(feature: gap.feature, list: list, decision: path)
    case .decision, .issue:
      return nil
    }
  }

  private func decisionExists(_ path: String) -> Bool {
    let file = folders.decisions.appending(path: path.dropFirst("decisions/".count))
    return FileManager.default.fileExists(atPath: file.path(percentEncoded: false))
  }

  /// Keeps each entry that still belongs, once; when recording, in its module's list, with
  /// every unlisted gap added.
  private func rewrite() throws {
    let modules = modules
    var kept: [String: [CoverageGap]] = [:]
    var listed = Set<String>()
    for (module, gaps) in try lists.read() {
      kept[module] = []
      for gap in gaps where listed.insert(gap.feature).inserted {
        guard let upstreamModule = modules[gap.feature], !implemented.contains(gap.feature) else {
          continue
        }
        kept[environment.mode == .record ? upstreamModule : module, default: []].append(gap)
      }
    }
    if environment.mode == .record {
      for feature in unimplemented where !listed.contains(feature.id) {
        kept[feature.module, default: []].append(CoverageGap(feature: feature.id, reference: nil))
      }
    }
    try lists.write(kept)
  }
}

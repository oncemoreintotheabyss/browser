extension ModuleDeclarations {
  /// The module's tables in the disassembly, one line each.
  func appendDisassembly(to lines: inout [String], indent: String) {
    lines.append("\(indent)  module slots \(slotCount)\(hasTopLevelAwait ? " await" : "")")
    for (index, request) in requestedModules.enumerated() {
      let attributes = request.attributes.map { " \($0.key)=\(quoted($0.value))" }.joined()
      let phase = request.isDeferred ? " defer" : ""
      lines.append(
        "\(indent)  request m\(index)\(phase) \(quoted(request.specifier))\(attributes)")
    }
    for entry in importEntries {
      lines.append(
        "\(indent)  import \(name(entry.importName)) from m\(entry.request) in s\(entry.slot)")
    }
    for entry in localExports {
      lines.append("\(indent)  export \(quoted(entry.exportName)) from s\(entry.slot)")
    }
    for entry in indirectExports {
      lines.append(
        "\(indent)  export \(quoted(entry.exportName)) from \(name(entry.importName)) of "
          + "m\(entry.request)")
    }
    for request in starExports {
      lines.append("\(indent)  export * from m\(request)")
    }
    if !variableSlots.isEmpty {
      lines.append("\(indent)  var \(variableSlots.map { "s\($0)" }.joined(separator: " "))")
    }
    for function in functions {
      lines.append("\(indent)  function \(function.function) in s\(function.slot)")
    }
  }

  private func name(_ importName: String?) -> String {
    importName.map(quoted) ?? "*"
  }

  private func quoted(_ text: String) -> String {
    "\"\(text)\""
  }
}

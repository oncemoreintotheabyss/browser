import JSParser

/// The SyntaxErrors of sloppy direct eval code's `var` and function
/// declarations, which depend on the scope the eval is in.
extension JSCompiler {
  /// EvalDeclarationInstantiation step 3 and PerformEval's check of
  /// `arguments` in parameters: a `var` or function name of the eval code
  /// may not be a lexical binding of a scope between the call and the
  /// caller's variable environment (Annex B.3.4 lets it be a catch
  /// parameter), and eval code in a function's parameter list may not
  /// declare `arguments`.
  ///
  /// ECMA-262 section 19.2.1.3: <https://tc39.es/ecma262/#sec-evaldeclarationinstantiation>
  static func checkEvalDeclarations(_ unit: CompilationUnit, site: DirectEvalSite)
    throws(JSCompileError)
  {
    let analysis = unit.analysis
    var names: Set<[UInt16]> = []
    for bindingID in analysis[analysis.rootScope].bindings {
      switch unit.placement(of: bindingID) {
      case .callerVariable, .global:
        names.insert(Array(unit.tree.name(analysis[bindingID].name).utf16))
      default: continue
      }
    }
    // A sloppy function's own lexical declarations are in an environment
    // inside its variable environment, though they share its scope here.
    for scope in site.scopes {
      let isVariableScope = scope.evalVariablesSlot != nil
      for binding in scope.bindings where names.contains(binding.name) {
        let name = String(decoding: binding.name, as: UTF16.self)
        if binding.kind == .lexical || binding.kind == .constant {
          throw syntaxError("Identifier '\(name)' has already been declared")
        }
        if isVariableScope, site.isInParameters,
          binding.kind == .parameter || name == "arguments"
        {
          throw syntaxError("'\(name)' cannot be declared by eval code in parameters")
        }
      }
      if isVariableScope { return }
    }
  }

  private static func syntaxError(_ message: String) -> JSCompileError {
    JSCompileError(message: message, offset: 0, isSyntaxError: true)
  }
}

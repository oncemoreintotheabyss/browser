import JSLexer

/// What a node is, with its children.
///
/// The cases follow the ESTree node types, with the differences listed in the package's `AGENT.md`.
/// Children are `JSNodeID`s and `JSNodeList`s into the same `JSSyntaxTree`; no case holds a reference,
/// so a node is plain bytes.
public enum JSNodeKind: Sendable, Hashable {
  // MARK: Programs

  /// A Script or a Module. `isStrict` is true for a Module or a Script with a `"use strict"` directive.
  case program(body: JSNodeList, sourceType: JSSourceType, isStrict: Bool)

  // MARK: Statements

  case blockStatement(body: JSNodeList)
  case breakStatement(label: JSNodeID?)
  case continueStatement(label: JSNodeID?)
  case debuggerStatement
  case doWhileStatement(body: JSNodeID, test: JSNodeID)
  case emptyStatement
  /// `isDirective` marks a member of a directive prologue; the expression is then a `stringLiteral`.
  case expressionStatement(expression: JSNodeID, isDirective: Bool)
  /// `left` is a `variableDeclaration`, a pattern, or an assignment target.
  case forInStatement(left: JSNodeID, right: JSNodeID, body: JSNodeID)
  case forOfStatement(left: JSNodeID, right: JSNodeID, body: JSNodeID, isAwait: Bool)
  /// `initializer` is a `variableDeclaration` or an expression.
  case forStatement(initializer: JSNodeID?, test: JSNodeID?, update: JSNodeID?, body: JSNodeID)
  case ifStatement(test: JSNodeID, consequent: JSNodeID, alternate: JSNodeID?)
  case labeledStatement(label: JSNodeID, body: JSNodeID)
  case returnStatement(argument: JSNodeID?)
  case switchCase(test: JSNodeID?, consequent: JSNodeList)
  case switchStatement(discriminant: JSNodeID, cases: JSNodeList)
  case throwStatement(argument: JSNodeID)
  case tryStatement(block: JSNodeID, handler: JSNodeID?, finalizer: JSNodeID?)
  case catchClause(parameter: JSNodeID?, body: JSNodeID)
  case whileStatement(test: JSNodeID, body: JSNodeID)
  case withStatement(object: JSNodeID, body: JSNodeID)

  // MARK: Declarations

  case classDeclaration(JSClass)
  case functionDeclaration(JSFunction)
  case variableDeclaration(kind: JSVariableKind, declarations: JSNodeList)
  case variableDeclarator(target: JSNodeID, initializer: JSNodeID?)

  // MARK: Modules

  case exportAllDeclaration(exported: JSNodeID?, source: JSNodeID, attributes: JSNodeList)
  /// `export` in front of a declaration: `export var a`, `export function f() {}`.
  case exportDeclaration(declaration: JSNodeID)
  /// `export default` in front of a function, a class, or an expression.
  case exportDefaultDeclaration(declaration: JSNodeID)
  /// `export { a, b as c }`, with `source` when it re-exports `from` another module.
  case exportNamedDeclaration(specifiers: JSNodeList, source: JSNodeID?, attributes: JSNodeList)
  /// `local` and `exported` are `identifier` or `stringLiteral` nodes.
  case exportSpecifier(local: JSNodeID, exported: JSNodeID)
  case importAttribute(key: JSNodeID, value: JSNodeID)
  /// `phase` is `defer` for `import defer * as ns from "module"`, whose one specifier is an
  /// `importNamespaceSpecifier`, and `evaluation` otherwise.
  case importDeclaration(
    specifiers: JSNodeList, source: JSNodeID, attributes: JSNodeList, phase: JSImportPhase)
  case importDefaultSpecifier(local: JSNodeID)
  case importNamespaceSpecifier(local: JSNodeID)
  /// `imported` is an `identifier` or a `stringLiteral`.
  case importSpecifier(imported: JSNodeID, local: JSNodeID)

  // MARK: Expressions

  /// Elements are expressions, `spreadElement`s, and `elision`s.
  case arrayExpression(elements: JSNodeList)
  case arrowFunctionExpression(JSFunction)
  case assignmentExpression(operator: JSAssignmentOperator, left: JSNodeID, right: JSNodeID)
  case awaitExpression(argument: JSNodeID)
  /// `left` is a `privateName` for `#name in object`.
  case binaryExpression(operator: JSBinaryOperator, left: JSNodeID, right: JSNodeID)
  case callExpression(callee: JSNodeID, arguments: JSNodeList, isOptional: Bool)
  /// The whole of an optional chain: the extent that `?.` short-circuits.
  case chainExpression(expression: JSNodeID)
  case classExpression(JSClass)
  case conditionalExpression(test: JSNodeID, consequent: JSNodeID, alternate: JSNodeID)
  /// A hole in an array literal or array pattern: `[a, , b]`.
  case elision
  case functionExpression(JSFunction)
  /// A reference, a binding, a label, or a property name, depending on where it is.
  case identifier(name: JSNameID)
  /// `import(source, options)`, `import.defer(source, options)` with phase `defer`, or
  /// `import.source(source)` with phase `source`.
  case importExpression(source: JSNodeID, options: JSNodeID?, phase: JSImportPhase)
  case logicalExpression(operator: JSLogicalOperator, left: JSNodeID, right: JSNodeID)
  /// `property` is an expression if `isComputed`, otherwise an `identifier` or a `privateName`.
  case memberExpression(object: JSNodeID, property: JSNodeID, isComputed: Bool, isOptional: Bool)
  case metaProperty(JSMetaPropertyKind)
  case newExpression(callee: JSNodeID, arguments: JSNodeList)
  /// Properties are `property` and `spreadElement` nodes.
  case objectExpression(properties: JSNodeList)
  case parenthesizedExpression(expression: JSNodeID)
  /// `#name`, without the `#`.
  case privateName(name: JSNameID)
  /// In an object literal or object pattern. `value` is a pattern inside an `objectPattern`.
  case property(key: JSNodeID, value: JSNodeID, kind: JSPropertyKind, flags: JSPropertyFlags)
  case sequenceExpression(expressions: JSNodeList)
  case spreadElement(argument: JSNodeID)
  case superExpression
  case taggedTemplateExpression(tag: JSNodeID, quasi: JSNodeID)
  /// `quasis` are `templateElement`s; there is one more of them than `expressions`.
  case templateLiteral(quasis: JSNodeList, expressions: JSNodeList)
  /// `cooked` is nil if the piece has an invalid escape, which only a tagged template allows.
  case templateElement(cooked: JSStringID?, raw: JSStringID, isTail: Bool)
  case thisExpression
  case unaryExpression(operator: JSUnaryOperator, argument: JSNodeID)
  case updateExpression(operator: JSUpdateOperator, argument: JSNodeID, isPrefix: Bool)
  case yieldExpression(argument: JSNodeID?, isDelegate: Bool)

  // MARK: Literals

  /// The digits are decimal, in `JSSyntaxTree.names`.
  case bigIntLiteral(digits: JSNameID)
  case booleanLiteral(value: Bool)
  case nullLiteral
  case numberLiteral(value: Double)
  /// The pattern is in `JSSyntaxTree.strings`, as written, lone surrogates included; the flags are
  /// in `JSSyntaxTree.names`.
  case regularExpressionLiteral(pattern: JSStringID, flags: JSNameID)
  case stringLiteral(value: JSStringID)

  // MARK: Patterns

  /// Elements are patterns, `assignmentPattern`s, `elision`s, and a final `restElement`.
  case arrayPattern(elements: JSNodeList)
  /// A target with a default: `left = right`.
  case assignmentPattern(left: JSNodeID, right: JSNodeID)
  /// Properties are `property` nodes and a final `restElement`.
  case objectPattern(properties: JSNodeList)
  case restElement(argument: JSNodeID)

  // MARK: Classes

  /// `value` is a `functionExpression`.
  case methodDefinition(
    key: JSNodeID, value: JSNodeID, kind: JSMethodKind, flags: JSClassElementFlags)
  case propertyDefinition(key: JSNodeID, value: JSNodeID?, flags: JSClassElementFlags)
  case staticBlock(body: JSNodeList)
}

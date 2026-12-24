/// What made a document not well-formed, or what limit it went past.
public enum XMLSyntaxErrorCode: String, Sendable {
  /// A start tag has the same attribute twice.
  case duplicateAttribute = "duplicate-attribute"
  /// The text ended inside markup or with elements still open.
  case unexpectedEndOfFile = "unexpected-end-of-file"
  /// A character the `Char` production excludes, such as U+0000 or U+FFFE.
  case invalidCharacter = "invalid-character"
  /// A character reference to a character the `Char` production excludes, or not a number.
  case invalidCharacterReference = "invalid-character-reference"
  /// A comment holds `--`, or ends with `--->`.
  case invalidComment = "invalid-comment"
  /// The XML declaration is malformed: its pseudo-attributes are missing, out of order, or
  /// have values the grammar does not allow.
  case invalidDeclaration = "invalid-declaration"
  /// Markup that is none of the grammar's: `<` or `<!` followed by something unexpected.
  case invalidMarkup = "invalid-markup"
  /// A name was expected and is missing, or holds a character names may not.
  case invalidName = "invalid-name"
  /// An attribute without `=` or a quoted value, or a value holding `<`.
  case invalidAttribute = "invalid-attribute"
  /// `]]>` in character data.
  case cdataSectionEndInText = "cdata-section-end-in-text"
  /// A reference to an entity that is not declared, or a reference not ended by `;`.
  case undeclaredEntity = "undeclared-entity"
  /// An end tag whose name is not the open element's.
  case mismatchedEndTag = "mismatched-end-tag"
  /// Attributes not separated by white space.
  case missingWhitespace = "missing-whitespace"
  /// A document with no root element.
  case missingRootElement = "missing-root-element"
  /// Content after the root element other than comments, processing instructions, and
  /// white space, or content before it other than those and the prolog.
  case contentOutsideRootElement = "content-outside-root-element"
  /// A processing instruction whose target is `xml` in any case, other than the XML
  /// declaration at the very start.
  case reservedProcessingInstructionTarget = "reserved-processing-instruction-target"
  /// A name that is not a `QName` (two colons, or one at either end), or a colon in a name
  /// that may have none, such as a processing instruction's target.
  case invalidQualifiedName = "invalid-qualified-name"
  /// A prefix with no namespace declaration in scope.
  case undeclaredPrefix = "undeclared-prefix"
  /// A namespace declaration Namespaces in XML 1.0 forbids: of the `xmlns` prefix, of `xml`
  /// to another namespace, of another prefix to the `xml` or `xmlns` namespace, or of a
  /// prefix to the empty string; or an element named with the `xmlns` prefix.
  case invalidNamespaceDeclaration = "invalid-namespace-declaration"
  /// A malformed document type declaration, or a malformed markup declaration in its
  /// internal subset.
  case invalidMarkupDeclaration = "invalid-markup-declaration"
  /// A document type declaration after the root element, or a second one.
  case misplacedDocumentType = "misplaced-document-type"
  /// A parameter entity reference inside a markup declaration of the internal subset
  /// (https://www.w3.org/TR/xml/#wfc-PEinInternalSubset).
  case parameterEntityInMarkupDeclaration = "parameter-entity-in-markup-declaration"
  /// A reference in an attribute value to an external or unparsed entity.
  case externalEntityReference = "external-entity-reference"
  /// An entity whose expansion refers to itself.
  case recursiveEntity = "recursive-entity"
  /// Entities expanded inside one another deeper than `XMLLimits.entityNesting`.
  case entityNestingTooDeep = "entity-nesting-too-deep"
  /// More entity references expanded than `XMLLimits.entityExpansions`.
  case tooManyEntityExpansions = "too-many-entity-expansions"
  /// A reference in content to an unparsed entity, one declared with `NDATA`.
  case unparsedEntityReference = "unparsed-entity-reference"
  /// An entity whose replacement text is not well-formed content where it is used: it closes
  /// an element it did not open, or leaves open one it did.
  case entityNotWellFormed = "entity-not-well-formed"
  /// More expanded entity text than `XMLLimits.amplificationRatio` times the document read,
  /// once past `XMLLimits.amplificationThreshold`.
  case amplificationTooLarge = "amplification-too-large"
  /// More elements open at once than `XMLLimits.nestingDepth`.
  case nestingTooDeep = "nesting-too-deep"
  /// More attributes on one start tag than `XMLLimits.attributesPerElement`.
  case tooManyAttributes = "too-many-attributes"
  /// A name longer than `XMLLimits.nameLength`.
  case nameTooLong = "name-too-long"
  /// Text, an attribute value, a comment, a CDATA section, or a processing instruction longer
  /// than `XMLLimits.contentLength`.
  case contentTooLong = "content-too-long"
  /// An encoding declaration that contradicts the bytes: a byte order mark of another
  /// encoding, or UTF-16 declared in a document whose bytes are not UTF-16.
  case encodingMismatch = "encoding-mismatch"
  /// An encoding declaration naming an encoding the Encoding Standard does not define.
  case unsupportedEncoding = "unsupported-encoding"
  /// Bytes that are not legal in the document's encoding.
  case invalidByteSequence = "invalid-byte-sequence"
}

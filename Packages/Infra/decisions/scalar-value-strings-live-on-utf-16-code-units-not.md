# Scalar value strings live on UTF-16 code units, not String

Chosen: `isScalarValueString` and `convertedToScalarValueString()` extend `Collection<UInt16>`, and the conversion returns a `String`.
Lone surrogates exist only as UTF-16 code units: JSHeap stores a JavaScript string as `ContiguousArray<UInt16>`, and HTMLParser takes a script's UTF-16 input as `some Collection<UInt16>`.
Converting to a `String` is where a USVString or a scalar value string crosses into the rest of the engine, so the conversion is the boundary, and a `String` is the scalar value string type.
This agrees with code unit substrings (`code-unit-substrings-return-a-string-with-u-fffd-for.md`): a lone surrogate becomes U+FFFD once it is in a `String`.
Rejected: putting them on `String`, where the predicate is always true and the conversion is the identity, which would only mislead.
Rejected: putting them on both, for the same reason.
Rejected: returning `[UInt16]` from the conversion, which would make every caller decode again; a JavaScript caller that needs code units takes the result's `utf16`.
The ASCII string and isomorphic string predicates stay on `String`: a lone surrogate is neither, and neither is the U+FFFD it becomes, so code units converted first get the same answer.

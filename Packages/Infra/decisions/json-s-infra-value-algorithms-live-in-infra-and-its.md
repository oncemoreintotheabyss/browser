# JSON's Infra-value algorithms live in Infra and its JavaScript-value algorithms are each engine's JSON.parse

Chosen: "parse a JSON string to an Infra value" and "serialize an Infra value to a JSON string" and "to JSON bytes" live in Infra, on its own `InfraValue`, with the repo's one JSON parser.
The JavaScript-value algorithms are, by the spec's own definition, a call to the realm's `%JSON.parse%` and `%JSON.stringify%`, so each engine's bindings call their realm's built-ins (as JavaScriptCoreEngine's `Body.js` already does), and no `ScriptEngineInterface` contract carries them.
JSInterpreter's `JSON.parse` has a second parser of the same grammar; it moves onto Infra's through a builder seam (#1819, #1820), since Infra is a leaf with no browser types and an engine can depend on it.
Infra follows the spec's result rather than its steps: an ordered map's array-index keys come first in ascending order, as an object's own property keys would, and serializing does the same.
"Parse JSON bytes to an Infra value" is not here: its first step is Encoding's UTF-8 decode, which lives in TextEncoding, which depends on Infra; callers decode with `Encoding.utf8Decode(_:)` and parse the string.
Rejected: a `ScriptEngineInterface` contract for JSON, as base64 had (#1745), because every JavaScript engine has `JSON.parse` already and the spec calls it.
Rejected: Infra's algorithms calling a script engine, which would make the leaf depend on one.
Rejected: Infra decoding UTF-8 itself with the standard library, which would be a second UTF-8 decoder beside TextEncoding's.

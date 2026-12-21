# nativejson-benchmark's roundtrip numbers are written as JavaScript writes them, not as the text had them

nativejson-benchmark's `data/roundtrip` expects a parser and serializer to give back the text they read, and seven of its files hold numbers that Infra's JSON does not give back: integers past 2^53, `0.0`, `-0.0`, and `1.7976931348623157e308`.
Infra's parser makes every number a double, as "parse a JSON string to an Infra value" says, and its serializer writes each with Number::toString, so those come out as `-1234567890123456800`, `0`, `0`, and `1.7976931348623157e+308`, as `JSON.stringify` writes them.
Keeping each number's text, or a wider integer, was rejected: the Infra standard's values are JavaScript's, and every browser gives the same output.
The seven files are support decisions in `Tests/SupportDecisions/nativejson-benchmark/data/roundtrip.json`, skipped as not supported, rather than expected failures, which would say Infra is wrong.

The JSON files are read as bytes and UTF-8 decoded with the standard library, a leading byte order mark dropped, rather than with TextEncoding's `Encoding.utf8Decode(_:)`.
TextEncoding depends on Infra, so linking it into Infra's tests links Infra twice and fails with duplicate symbols.
The standard library replaces each maximal ill-formed subsequence with U+FFFD, as Encoding's UTF-8 decoder does.

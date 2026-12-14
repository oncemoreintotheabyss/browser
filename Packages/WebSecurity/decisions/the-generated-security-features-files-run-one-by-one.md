# The generated security-features files run one by one

(issue 1042), replacing the `spec.src.json` evaluation, which counted every case twice: once as the JSON's own result and again inside the generated files reported as not run.
Mixed content went from 468 of 2,752 to 542 of 2,284, Upgrade Insecure Requests from 492 of 1,474 to 324 of 982.
The generated page is read with the repo's parsers (issue 1353): `HTMLParser`'s tokenizer for the `<meta>` and the inline scripts, `JSParser` for the `TestCase(...)` call's array of object literals, both test-only dependencies.
This reverses the first version, which matched the `<meta>`'s line and the array's brackets as text: it worked only while the generator kept its formatting, and would misread silently when it changed.

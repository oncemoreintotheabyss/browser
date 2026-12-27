# The webref readers read its curated JSON, not its IDL text

The readers take webref's `curated` branch, whose `ed/` folder holds the crawled extracts with webref's patches applied, and read its JSON: `css.json` and `css/`, `elements/`, `dfns/`, and `idlparsed/`.
The `main` branch's raw extracts were rejected: they carry the errors the curated data patches out, and browsers' own tooling reads the curated data.
Parsing the `.idl` files with the WebIDL package was rejected: ConformanceRunner depends on no other package, and `idlparsed/` already holds each spec's IDL parsed, with its partials and `includes` statements apart, which is all the merge needs.
`idlnamesparsed/`, which merges each name across specs, was rejected because it drops which spec each partial's members come from, and a gap is filed by that spec.
Content attributes come from `dfns/` (`element-attr` definitions), since `elements/` lists only element names and interfaces.

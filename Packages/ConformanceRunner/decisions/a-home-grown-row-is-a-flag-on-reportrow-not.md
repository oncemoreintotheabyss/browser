# A home-grown row is a flag on ReportRow, not a pseudo-suite

Tests written in this repo, to be upstreamed later (#1738), report through `ReportRow(isHomeGrown: true)`: the row's `suite` is a folder in the package's `Tests/Fixtures/`, its record's `revision` is `home-grown`, and its record carries `homeGrown: true`.

Rejected: a fake suite linked into `Suites/` so the existing lookup works.
`Suites/` holds pinned upstream checkouts that `script/fetch-suite` manages, and a revision read from a link there would claim an upstream commit the tests never had.

Rejected: telling home-grown rows apart by a naming convention, such as a `home-grown` prefix on the name.
The site would have to parse names, and a row moved upstream would change name and lose its history.

The field is left out of an upstream row's record, so no committed result changes.

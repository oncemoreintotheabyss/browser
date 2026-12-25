# Intl.Locale's options are checked by parsing a tag made around them

The constructor checks a `script` option by parsing `und-<script>` with the Intl package's `LanguageTag(parsing:)` and asking that the result be nothing but `und` and that script, and likewise for `region`, `variants`, and the keyword options (`und-u-<key>-<value>`).
The grammar of UTS 35 then has one implementation, the Intl package's parser, which stays internal.
Rejected: making the Intl package's `Subtag` checks public, a second pull request in another package for four one-line checks.
Rejected: writing the checks here, a second copy of the grammar.

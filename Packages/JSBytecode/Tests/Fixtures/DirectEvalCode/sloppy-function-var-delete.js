function outer(existing) {
  eval("");
}
// eval code:
var added;
// Once deleted from the caller's eval-variables object, `added` goes on
// outward: past the caller's parameters, it is a global's to delete.
(function () { return delete added; });
(function () { return delete existing; });

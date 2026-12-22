function outer(existing) {
  eval("");
}
// eval code:
var existing = 1;
var added = 2;
function declared() { return added; }
added;

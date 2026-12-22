function outer(declared) {
  try {} catch (caught) {
    eval("");
  }
}
// eval code:
var declared, caught;

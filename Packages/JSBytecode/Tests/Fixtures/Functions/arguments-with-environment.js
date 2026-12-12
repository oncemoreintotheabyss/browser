function f() {
  var t = typeof arguments;
  var r = 1;
  return t + (() => r)();
}

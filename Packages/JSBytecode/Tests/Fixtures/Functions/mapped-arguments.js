function f(a, b, a) {
  arguments[1] = 2;
  return a + b;
}
function g(a = 1) {
  return arguments;
}

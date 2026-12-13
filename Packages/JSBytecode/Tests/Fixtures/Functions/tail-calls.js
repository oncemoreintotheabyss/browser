"use strict";
function f(n, g) {
  if (n) return g(n - 1);
  try {
    return g(n);
  } catch (e) {
    return n ? g(1) : n || g`${2}`;
  }
}
var h = (g) => (0, g());

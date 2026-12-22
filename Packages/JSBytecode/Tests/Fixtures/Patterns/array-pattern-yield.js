function* g(iterable) {
  let a;
  [a = yield] = iterable;
}

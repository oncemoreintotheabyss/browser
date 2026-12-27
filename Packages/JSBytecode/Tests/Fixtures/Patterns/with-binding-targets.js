var scope = {};
with (scope) {
  var { [key]: keyed = fallback, ...rest } = source;
  var [element = fallback] = source;
  ({ [key]: assigned } = source);
}

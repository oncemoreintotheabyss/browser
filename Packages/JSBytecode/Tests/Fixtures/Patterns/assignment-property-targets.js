function assign(source, target, key) {
  [target.first = 1, ...target[key]] = source;
  ({ a: (target.a), ...target.rest } = source);
}

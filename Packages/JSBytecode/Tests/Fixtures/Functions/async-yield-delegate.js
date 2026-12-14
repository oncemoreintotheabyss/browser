async function* outer(inner) {
  return yield* inner;
}

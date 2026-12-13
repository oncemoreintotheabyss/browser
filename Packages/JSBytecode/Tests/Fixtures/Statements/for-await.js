async function first(items) {
  for await (const item of items) {
    if (item) return item;
  }
}

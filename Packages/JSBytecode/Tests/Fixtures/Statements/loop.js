function sum(limit) {
  let total = 0;
  for (let index = 0; index < limit; index++) {
    if (index % 2 === 0) continue;
    total += index;
  }
  return total;
}
sum(10);

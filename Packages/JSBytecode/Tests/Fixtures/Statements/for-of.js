let names = [];
for (const value of ["a", "b"]) {
  if (value === "b") break;
  names.push(() => value);
}

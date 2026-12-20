let error = "none";
try {
  new Blob(["a"]);
} catch (thrown) {
  error = thrown.constructor.name;
}
console.log(typeof TextEncoder, error);

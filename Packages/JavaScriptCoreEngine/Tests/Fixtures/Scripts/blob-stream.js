const blob = new Blob(["PASS"]);
const reader = blob.stream().getReader();
reader.read().then(({ value }) => console.log(String.fromCharCode(...value), value.constructor.name, blob.stream() !== blob.stream()));

const events = [];
const reader = new FileReader();
for (const type of ["loadstart", "progress", "load", "loadend"]) {
  reader.addEventListener(type, () => events.push(`${type}:${reader.readyState}`));
}
reader.onloadend = () => {
  console.log(events.join(" "), reader.result);
  const next = new FileReader();
  next.onload = () => console.log(next.result);
  next.readAsDataURL(new Blob(["hi"]));
};
reader.readAsText(new Blob([new Uint8Array([0xFE, 0xFF, 0x00, 0x68, 0x00, 0x69])]));
const thrown = [() => reader.readAsText(new Blob(["again"])), () => reader.readAsArrayBuffer("not a blob")].map((call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.name;
  }
});
console.log(reader.readyState, FileReader.LOADING, thrown.join(" "));

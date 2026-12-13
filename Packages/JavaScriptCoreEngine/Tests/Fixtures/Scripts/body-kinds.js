const fromBlob = new Response(new Blob(["b"], { type: "Text/X" }));
const fromParams = new Response(new URLSearchParams("a=1 2"));
const form = new FormData();
form.append("name", "line\nbreak");
form.append("file", new Blob(["data"], { type: "text/x" }), "f.txt");
const fromForm = new Response(form);
console.log(fromBlob.headers.get("content-type"), fromParams.headers.get("content-type"),
  /^multipart\/form-data; boundary=-+formdata-abyss-[0-9a-z]+$/.test(fromForm.headers.get("content-type")));

const typed = new Response("x", { headers: { "Content-Type": "TEXT/plain;Charset=\"utf-8\", text/html" } });
Promise.all([
  typed.blob(),
  fromParams.text(),
  fromForm.formData(),
  new Response("a=1&b=%C3%A9", { headers: { "Content-Type": "application/x-www-form-urlencoded" } }).formData(),
  new Response("x").formData().catch((error) => error.constructor.name),
  new Response("x", { headers: { "Content-Type": "multipart/form-data" } }).formData()
    .catch((error) => error.constructor.name),
]).then(([blob, text, parsed, encoded, untyped, noBoundary]) => {
  const file = parsed.get("file");
  console.log(blob.type, text, JSON.stringify(parsed.get("name")), file.name, file.type,
    encoded.get("b"), untyped, noBoundary);
  return file.text();
}).then((contents) => console.log(contents));

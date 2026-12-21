const blob = new Blob(["Blob's data"], { type: "text/plain" });
const url = URL.createObjectURL(blob);
const uuid = "[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}";
console.log(new RegExp(`^blob:https://example\\.org/${uuid}$`).test(url));

fetch(url);
const request = new Request(url + "#part");
URL.revokeObjectURL(url);
fetch(request);
fetch(url);

try {
  URL.createObjectURL({});
} catch (error) {
  console.log(error.constructor.name);
}

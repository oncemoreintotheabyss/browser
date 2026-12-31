const response = new Response("abc");
const text = response.text();
let thrown = "none";
try {
  response.body.getReader();
} catch (error) {
  thrown = error.constructor.name;
}
console.log(response.bodyUsed, response.body.locked, thrown);
text.then((value) => console.log("text", value));

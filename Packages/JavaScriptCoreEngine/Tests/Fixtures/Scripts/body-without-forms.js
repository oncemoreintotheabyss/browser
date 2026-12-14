const errors = [];
try {
  new Response(new FormData());
  errors.push("none");
} catch (error) {
  errors.push(error.constructor.name);
}
const init = { headers: { "Content-Type": "application/x-www-form-urlencoded" } };
Promise.all([
  new Response("a=b", init).blob().then((blob) => blob.type, (error) => error.constructor.name),
  new Response("a=b", init).formData().then(() => "none", (error) => error.constructor.name),
]).then((names) => console.log(errors.concat(names).join(" ")));

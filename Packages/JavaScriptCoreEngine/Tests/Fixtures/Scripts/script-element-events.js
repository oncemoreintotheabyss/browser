const parsed = document.getElementById("parsed");
parsed.addEventListener("error", (event) => {
  console.log(`error ${event.isTrusted} ${event.target === parsed}`);
});
console.log("listening");

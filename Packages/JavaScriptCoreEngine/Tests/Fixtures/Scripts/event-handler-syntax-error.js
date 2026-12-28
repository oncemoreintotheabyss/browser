window.addEventListener("error", (event) => console.log("error", event.error instanceof SyntaxError));
console.log(document.getElementById("broken").onclick);

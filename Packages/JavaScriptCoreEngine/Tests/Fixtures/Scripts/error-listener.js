window.addEventListener("error", (event) => {
  console.log(`error event: ${event.error instanceof ReferenceError} ${event.message}`);
});

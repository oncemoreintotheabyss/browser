(async () => {
  const controller = new AbortController();
  const response = await fetch("data", { signal: controller.signal });
  controller.abort();
  for (let read = 0; read < 2; read++) await response.text().catch((error) => console.log(error.name));
})();

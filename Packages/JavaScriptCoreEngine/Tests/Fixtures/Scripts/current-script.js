{
  const current = document.currentScript;
  console.log(current === null ? "null" : `${current.localName} ${current.id}`);
}

const other = document.implementation.createHTMLDocument("");
console.log(
  document.documentElement.clientWidth, document.documentElement.clientHeight,
  document.body.clientWidth, document.body.clientHeight,
  other.documentElement.clientWidth, other.body.clientWidth);

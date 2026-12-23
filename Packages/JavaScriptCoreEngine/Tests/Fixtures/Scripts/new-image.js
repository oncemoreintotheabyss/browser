const image = new Image(10, -1);
console.log(
  `${image instanceof HTMLImageElement} ${image.localName} ` +
  `${image.getAttribute("width")} ${image.getAttribute("height")} ${Image.prototype === HTMLImageElement.prototype}`);
image.src = "made.png";
try {
  Image();
} catch (error) {
  console.log(error.name);
}

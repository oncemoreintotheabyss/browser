const decoded = document.createElement("img");
decoded.onload = () => console.log(
  `load ${decoded.naturalWidth}x${decoded.naturalHeight} ${decoded.width}x${decoded.height} ` +
  `${decoded.complete}`);
decoded.src = "a.png";

const sized = document.createElement("img");
sized.setAttribute("width", "10");
sized.height = 20;
sized.onload = () => console.log(`sized ${sized.width}x${sized.height}`);
sized.src = "b.png";

const broken = document.createElement("img");
broken.onerror = () => console.log(`error ${broken.naturalWidth} ${broken.complete}`);
broken.src = "c.txt";

console.log(`${decoded.complete} ${decoded.naturalWidth} ${new Image().complete}`);

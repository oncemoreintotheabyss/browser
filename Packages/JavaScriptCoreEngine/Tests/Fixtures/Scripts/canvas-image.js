function read(image) {
  const canvas = document.createElement("canvas");
  const context = canvas.getContext("2d");
  context.drawImage(image, 0, 0);
  const imageData = context.getImageData(0, 0, image.clientWidth, image.clientHeight);
  return `${imageData.width}x${imageData.height} ${Array.from(imageData.data.slice(0, 8))} ` +
    `${Array.from(imageData.data.slice(-4))}`;
}

function failure(action) {
  try {
    action();
    return "none";
  } catch (error) {
    return error.name;
  }
}

const canvas = document.createElement("canvas");
const context = canvas.getContext("2d");
console.log(
  `${canvas.width}x${canvas.height} ${context === canvas.getContext("2d")} ` +
  `${canvas.getContext("webgl")} ${context instanceof CanvasRenderingContext2D} ` +
  `${context.canvas === canvas} ${new ImageData(2, 3).data.length} ` +
  `${failure(() => context.getImageData(0, 0, 0, 1))} ${document.body.clientWidth}`);

const clean = document.createElement("img");
clean.crossOrigin = "anonymous";
clean.onload = () => console.log(`clean ${read(clean)}`);
clean.src = "clean.png";

const tainted = document.createElement("img");
tainted.onload = () => console.log(`tainted ${failure(() => read(tainted))}`);
tainted.src = "tainted.png";

const broken = document.createElement("img");
broken.onerror = () => console.log(`broken ${failure(() => read(broken))}`);
broken.src = "broken.png";

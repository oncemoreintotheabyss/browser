const guide = document.getElementById("guide");
const region = document.getElementById("region");
console.log(
  guide.relList.supports("noopener"), guide.relList.supports("NoReferrer"),
  region.relList.supports("opener"), guide.relList.supports("stylesheet"),
  guide.relList.supports(""));

try {
  guide.classList.supports("noopener");
} catch (error) {
  console.log(error instanceof TypeError);
}

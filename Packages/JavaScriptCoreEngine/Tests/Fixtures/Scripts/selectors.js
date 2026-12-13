console.log(
  document.querySelectorAll(".item").length,
  document.querySelector("li").textContent,
  document.querySelector("#none")
);
const named = document.getElementById("named");
console.log(named.matches("p"), named.matches(".item"), named.closest("div").id, named.closest("ul"));
console.log(document.getElementById("list").querySelectorAll("li").length);
try {
  document.querySelector("!");
} catch (error) {
  console.log(error.name);
}

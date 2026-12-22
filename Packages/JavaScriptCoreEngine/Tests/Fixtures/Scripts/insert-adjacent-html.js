document.body.innerHTML = `<div id="parent"><p id="target">middle</p></div>`;
const target = document.getElementById("target");
target.insertAdjacentHTML("beforebegin", "<i>1</i>");
target.insertAdjacentHTML("AfterBegin", "<b>2</b>");
target.insertAdjacentHTML("beforeend", "<b>3</b>4");
target.insertAdjacentHTML("afterend", "<i>5</i>");
console.log(document.getElementById("parent").innerHTML);

const row = document.createElement("table");
row.innerHTML = "<tr></tr>";
row.firstChild.firstChild.insertAdjacentHTML("beforeend", "<td>cell</td>");
console.log(row.innerHTML);

const errors = [];
for (const attempt of [
  () => target.insertAdjacentHTML("middle", "x"),
  () => document.createElement("div").insertAdjacentHTML("afterend", "x"),
  () => document.documentElement.insertAdjacentHTML("beforebegin", "x"),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (error) {
    errors.push(error.name);
  }
}
console.log(errors.join(" "));

const division = document.createElement("div");
division.setHTMLUnsafe("<script>1</script><i onclick=x>2</i>");
console.log(division.innerHTML, typeof division.setHTML, typeof Document.parseHTML);
console.log(Document.parseHTMLUnsafe("<p>1").body.innerHTML);

try {
  division.setHTMLUnsafe("x", { sanitizer: {} });
} catch (error) {
  console.log(error.name);
}

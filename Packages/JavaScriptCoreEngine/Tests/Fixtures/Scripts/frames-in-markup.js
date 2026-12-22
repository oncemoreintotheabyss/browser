const blank = document.getElementById("blank");
console.log(blank.contentWindow !== null, blank.contentDocument.body.localName, window.length,
  blank.contentWindow.parent === window);

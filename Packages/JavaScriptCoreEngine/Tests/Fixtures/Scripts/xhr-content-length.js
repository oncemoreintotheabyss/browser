for (const url of ["known", "longer", "encoded"]) {
  const xhr = new XMLHttpRequest();
  const log = (event) => console.log(url, event.type, event.loaded, event.total, event.lengthComputable);
  for (const type of ["progress", "load", "loadend"]) xhr.addEventListener(type, log);
  xhr.open("GET", url);
  xhr.send();
}

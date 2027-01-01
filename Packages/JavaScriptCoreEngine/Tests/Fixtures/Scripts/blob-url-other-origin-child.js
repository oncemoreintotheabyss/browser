URL.revokeObjectURL(parent.blobURL);
fetch(parent.blobURL);
parent.fetch(parent.blobURL);

const url = URL.createObjectURL(new Blob(["child's"]));
parent.console.log(url.startsWith("blob:null/"));
fetch(url);
parent.fetch(url);

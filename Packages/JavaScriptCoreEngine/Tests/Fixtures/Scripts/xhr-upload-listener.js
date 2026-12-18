// A request whose upload object has a listener asks for a CORS preflight; one without does not.
const watched = new XMLHttpRequest();
watched.upload.addEventListener("progress", () => {});
watched.open("POST", "https://other.example/upload");
watched.send("hi");

const unwatched = new XMLHttpRequest();
unwatched.open("POST", "https://other.example/upload");
unwatched.send("hi");

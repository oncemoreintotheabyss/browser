const thrown = (call) => {
  try {
    call();
    return "nothing";
  } catch (error) {
    return error.name;
  }
};

console.log(typeof atob, typeof btoa);
console.log(btoa("hi"), btoa("ÿþ"), atob("aGk="), atob(" aG k"), atob("//4=").charCodeAt(1));
console.log(thrown(() => atob("a")), thrown(() => btoa("Ā")), thrown(() => atob()),
  thrown(() => btoa(Symbol())));
console.log(btoa(undefined));

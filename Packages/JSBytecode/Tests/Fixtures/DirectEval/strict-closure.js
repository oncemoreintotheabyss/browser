"use strict";
function outer(parameter) {
  let counter = 1;
  const limit = 2;
  return function inner() {
    return eval("parameter + counter + limit");
  };
}

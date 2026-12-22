"use strict";
function outer(parameter) {
  let counter = 1;
  const limit = 2;
  return function inner() {
    return eval("");
  };
}
// eval code:
counter = parameter + limit;
limit = 0;
inner = 1;
typeof missing;
function nested() { return counter; }

function pick({ name, tags: [first = "none", ...others] }) {
  return name + first + others.length;
}

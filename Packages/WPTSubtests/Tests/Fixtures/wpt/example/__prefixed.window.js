// A test whose name starts with underscores, as cookies/prefix/__host.header.html's does:
// wpt's manifest skips only names that start with a dot.
test(() => {}, "a test named with a leading underscore");

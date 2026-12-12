function tag(strings, ...values) { return strings.raw.join("") + values.length; }
const logger = { tag };
tag`a${1}b\unicode`;
logger.tag`escaped \x41${2}`;

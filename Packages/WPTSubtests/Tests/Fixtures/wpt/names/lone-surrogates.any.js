// META: title=Subtests whose names hold lone surrogates

test(() => {}, "lead \uD834 alone");
test(() => {}, "trail \uDF06 alone");
test(() => {}, "\uD834A\uDF06A pair broken");
test(() => {}, "\uD834\uDF06 paired");
test(() => {}, "two leads \uD800\uD801 then a trail \uDC00");

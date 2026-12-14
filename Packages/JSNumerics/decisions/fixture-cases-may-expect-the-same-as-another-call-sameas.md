# Fixture cases may expect "the same as another call" (`sameAs`)

Many test262 assertions compare two calls (`parseInt("0X6") === parseInt("6", 16)`) and porting them as written keeps the fixture faithful to upstream.
Loop-driven upstream tests are rewritten as loops in the Swift tests, each naming its upstream file.

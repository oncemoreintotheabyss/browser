# The tests run in a release build

`script/test` is `swift test -c release -Xswiftc -enable-testing`: the property escape tests take about 90 seconds of wall time in debug and 4 in release.
Rejected: sampling the property escape tests (they are the only check on the ICU data).

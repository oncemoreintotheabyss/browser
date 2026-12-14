# Fixture files are JSON, one object per case, each case naming its upstream file

Rejected: one fixture per upstream file, which would be several hundred tiny files for the radix tests alone.
Numbers are strings because JSON has no NaN, infinities or negative zero.

# "Get, decode, and split" and "collect an HTTP quoted string" are written here

although `MIMESniffing` has internal copies for "extract a MIME type": they are Fetch's algorithms, and making `MIMESniffing`'s public is a separate change to that package.
Merge them when one of them changes.

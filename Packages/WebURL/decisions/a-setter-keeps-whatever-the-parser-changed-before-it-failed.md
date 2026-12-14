# A setter keeps whatever the parser changed before it failed, because the standard's parser modifies the URL in place

Setting `host` to `example.org:99999` changes the host and leaves the port.

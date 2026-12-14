# The host types are nested in `WebURL` (`WebURL.Host`, `WebURL.IPv4Address`, `WebURL.IPv6Address`)

The module and its main type share a name, so `WebURL.Host` written in another package always resolves to the nested type; top-level types could not be qualified by module name.
Nesting also keeps `IPv4Address` and `IPv6Address` from colliding with the Network framework's types.

# An IP address is a canonicalized host (5.1.2) as the URL serializes it, IPv6 in brackets

The draft's canonicalization accepts only domain labels, which would leave cookies unusable on IP hosts; browsers keep cookies on them host-only.
Domain matching (5.1.3) still refuses to match a subdomain against an IP address.

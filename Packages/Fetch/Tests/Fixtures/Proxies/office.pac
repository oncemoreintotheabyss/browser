// A proxy auto-configuration script as an office network hands out: the intranet direct,
// SOCKS for one host, https through one proxy, and everything else through another with a
// direct fallback.
function FindProxyForURL(url, host) {
  if (dnsDomainIs(host, ".intranet.test")) {
    return "DIRECT";
  }
  if (host == "socks.test") {
    return "SOCKS socks-proxy.test:1080";
  }
  if (url.substring(0, 6) == "https:") {
    return "PROXY secure-proxy.test:3129";
  }
  return "PROXY proxy.test:3128; DIRECT";
}

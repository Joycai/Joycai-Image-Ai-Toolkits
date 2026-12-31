/// Normalize a base URL before appending a protocol path or comparing routes.
String trimBaseUrl(String endpoint) {
  var base = endpoint.trim();
  while (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  return base;
}

# Home LAN served by the router; a subnet change is an edit here only
rec {
  # First three octets of the /24
  prefix = "10.0.1";
  prefixLength = 24;
  subnet = "${prefix}.0/${toString prefixLength}";
  gateway = "${prefix}.1";
  rangeEnd = "${prefix}.255";
}

rec {
  host = "ix";
  port = 29293;
  url = "http://${host}:${toString port}";
  # The describe mod's listener on 127.0.0.1, behind Caddy (PORT in the mod)
  describePort = 29400;
}

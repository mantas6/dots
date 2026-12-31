# Local Redis for the projects agents develop and test
{...}: {
  flake.modules.nixos."agents-t3code-v2" = {...}: {
    services.redis.servers.agents = {
      enable = true;
      port = 6379;
    };
  };
}

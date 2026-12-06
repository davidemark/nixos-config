# Local Ollama for developing with Spring AI, on master and soyo only (not t480, hp, d3d3, s720).
# Listens on localhost only (http://localhost:11434, the Spring AI default): no port is opened in the firewall
# and OLLAMA_HOST is never 0.0.0.0. To use it from another PC, go through Tailscale (not configured here).
# The package is left at its default (the CPU build); master switches to the Vulkan build in its own configuration.
# Models are NOT declared here (they are GBs): pull them by hand with `ollama pull <model>`.
{ ... }:

{
  services.ollama = {
    enable = true;
    host = "127.0.0.1";
    port = 11434;
    openFirewall = false;
  };
}

# Git identity for every workstation. Commits use the GitHub noreply address, so the real email never
# lands in public repos (it was scraped from the commits of pinolo and banchina, 2026-12-01).
# An old ~/.gitconfig still wins over this module: keep user.email out of it (or set the same noreply value).
{ ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "davidemark";
        email = "113115443+davidemark@users.noreply.github.com";
      };
      init.defaultBranch = "master";
    };
  };
}

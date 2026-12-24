# Starship prompt.
{ config, pkgs, ... }:

{
  # Light prompt: user@host, directory, git branch and state, no modules for the languages
  programs.starship = {
    enable = true;
    enableBashIntegration = true;
    settings = {
      add_newline = false;
      format = "$username$hostname$directory$git_branch$git_status$nix_shell$cmd_duration$character";
      # Starship shows user and host only over ssh: here always, e.g. davidemark@t480
      username = {
        show_always = true;
        format = "[$user]($style)";
      };
      hostname = {
        ssh_only = false;
        format = "[@$hostname]($style) ";
      };
      directory.truncation_length = 3;
      git_branch.format = "[ $branch]($style) ";
      git_status.format = "([$all_status$ahead_behind]($style) )";
      cmd_duration.min_time = 3000;
    };
  };
}

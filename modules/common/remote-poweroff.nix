# Lets davidemark power off and reboot without a password, on every workstation.
# - polkit: plain `poweroff` and `reboot` work in any of his shells, ssh included (a local graphical session already
#   could; over ssh logind asked for authentication). This covers every key that logs in as davidemark.
# - sudo: `sudo -n systemctl poweroff`, used by the remote poweroff scripts; that exact command only.
{ ... }:

{
  security.sudo.extraRules = [
    {
      users = [ "davidemark" ];
      commands = [
        {
          command = "/run/current-system/sw/bin/systemctl poweroff";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  security.polkit.enable = true;
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      var allowed = [
        "org.freedesktop.login1.power-off",
        "org.freedesktop.login1.power-off-multiple-sessions",
        "org.freedesktop.login1.reboot",
        "org.freedesktop.login1.reboot-multiple-sessions"
      ];
      if (subject.user == "davidemark" && allowed.indexOf(action.id) >= 0) {
        return polkit.Result.YES;
      }
    });
  '';
}

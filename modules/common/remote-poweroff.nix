# Lets davidemark power the machine off over ssh without a password, and nothing more:
#   ssh davidemark@<host> 'sudo -n systemctl poweroff'
# The rule names the exact command and its single argument, so no reboot, no other
# systemctl verb and no extra arguments are allowed.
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
}

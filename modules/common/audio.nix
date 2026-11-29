# PipeWire audio with realtime scheduling (RTKit), and the mute state of speakers and microphone at login.
{ config, lib, pkgs, ... }:

let
  cfg = config.my.audio;

  # Sets the mute state of every sink and source (monitors excluded) once PipeWire is up. The key LEDs of the
  # ThinkPad (audio-mute, audio-micmute triggers) follow the ALSA switches of the built-in card, so muting that
  # device keeps them in step. $1 is 1 for muted, 0 for unmuted.
  setMute = pkgs.writeShellScript "audio-startup-mute" ''
    state=$1
    pactl=${pkgs.pulseaudio}/bin/pactl
    for _ in $(seq 20); do
      $pactl list short sinks | grep -q . && $pactl list short sources | grep -qv '\.monitor' && break
      sleep 1
    done
    sleep 2  # let WirePlumber restore its saved volumes first
    $pactl list short sinks | cut -f2 | while read -r n; do $pactl set-sink-mute "$n" "$state"; done
    $pactl list short sources | cut -f2 | grep -v '\.monitor$' | while read -r n; do $pactl set-source-mute "$n" "$state"; done
  '';
in
{
  options.my.audio.startMuted = lib.mkEnableOption "speakers and microphone muted at every login (default: both unmuted)";

  config = {
    # PipeWire asks RTKit for realtime priority; without it the journal logs
    # "RTKit error: ServiceUnknown" and audio can crackle under load.
    security.rtkit.enable = true;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };

    # At login, after PipeWire and WirePlumber: muted on the hosts with startMuted (t480), unmuted everywhere else.
    # A device that connects later (Bluetooth headset) keeps the state WirePlumber saved for it.
    systemd.user.services.audio-startup-mute = {
      description = "Set the mute state of speakers and microphone at login";
      after = [ "pipewire.service" "wireplumber.service" ];
      wants = [ "pipewire.service" "wireplumber.service" ];
      wantedBy = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${setMute} ${if cfg.startMuted then "1" else "0"}";
      };
    };
  };
}

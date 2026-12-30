# Dictation: Super+D starts and stops it, and what I said is typed at the cursor.
# voxtype runs the Whisper speech model on the GPU.
{
  pkgs,
  lib,
  osConfig,
  ...
}:

let
  enabled = osConfig.gav.features.dictation.enable;

  model = pkgs.fetchurl {
    url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin";
    sha256 = "1qm7zxamlvac564c3270wqqqks5wc7532q3fqi01zbfmkiq22hir";
  };

  # Spots speech, so a silent recording isn't typed as "Thank you."
  vadModel = pkgs.fetchurl {
    url = "https://huggingface.co/ggml-org/whisper-vad/resolve/main/ggml-silero-v6.2.0.bin";
    hash = "sha256-KqJpt4XutTqCmDogUB3ffB2cSOM6tjpBORrGyff7aYc=";
  };

  # dictate toggle|start|stop: voxtype, but it says so when no microphone is plugged in.
  dictate = pkgs.writeShellApplication {
    name = "dictate";
    runtimeInputs = [
      pkgs.jq
      pkgs.pipewire
    ];
    text = ''
      if [ "$1" != stop ] && [ "$(voxtype status)" = idle ] \
        && ! pw-dump | jq -e 'any(.[]; .info.props?."media.class" == "Audio/Source")' >/dev/null; then
        exec noctalia msg osd-show microphone-off "No microphone"
      fi
      exec voxtype record "$1"
    '';
  };
in
lib.mkMerge [
  # Off: the keys stay bound, so say why nothing happens.
  (lib.mkIf (!enabled) {
    home.packages = [
      (pkgs.writeShellScriptBin "dictate" ''
        [ "$1" = stop ] || exec noctalia msg osd-show microphone-off "Dictation is off"
      '')
    ];
  })

  (lib.mkIf enabled {
    home.packages = [ dictate ];

    # Umbriel only: the window being dictated into glows with my voice.
    systemd.user.services.dictation-glow = lib.mkIf osConfig.gav.sessions.umbriel {
      Unit = {
        Description = "Glow on the window being dictated into";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
        ConditionEnvironment = "UMBRIEL_SOCKET";
      };
      Service = {
        Environment = "PATH=${lib.makeBinPath [ osConfig.programs.umbriel.package ]}";
        ExecStart = "${lib.getExe pkgs.python3} -I ${./dictation/glow.py}";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    services.voxtype = {
      enable = true;
      package = pkgs.voxtype-vulkan;
      settings = {
        state_file = "auto"; # needed by `dictate toggle`
        hotkey.enabled = false; # the compositor bind does it
        osd.enabled = false; # Noctalia's privacy icon shows the mic is on
        audio.feedback = {
          enabled = true;
          theme = "subtle";
        };
        audio.duck_media = true; # turn music and videos down while I talk
        whisper = {
          model = "${model}";
          language = "en";
        };
        vad = {
          enabled = true;
          model = "${vadModel}";
        };
        # Shortcuts are off while it types on Hyprland, in case Super is still held down.
        output.pre_output_command = ''[ -z "$HYPRLAND_INSTANCE_SIGNATURE" ] || hyprctl eval 'hl.dispatch(hl.dsp.submap("dictation"))' '';
        output.post_output_command = ''[ -z "$HYPRLAND_INSTANCE_SIGNATURE" ] || hyprctl eval 'hl.dispatch(hl.dsp.submap("reset"))' '';
        # dotool acts like a real keyboard; wtype garbles text in X11 apps.
        output.driver_order = [
          "dotool"
          "wtype"
          "clipboard"
        ];
        output.notification = {
          on_recording_start = false; # the bar and mic popup already show it
          on_transcription = false;
        };
      };
    };
    # The service needs sh and hyprctl on its PATH for the two commands above.
    systemd.user.services.voxtype.Service.Environment = lib.mkForce [
      "PATH=${
        lib.makeBinPath [
          pkgs.coreutils
          pkgs.which
        ]
      }:/run/current-system/sw/bin"
      "XDG_RUNTIME_DIR=%t"
    ];
  })
]

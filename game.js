(() => {
  "use strict";

  const launchButton = document.querySelector("#start-button");
  const status = document.querySelector("#game-message");
  const touchControls = document.querySelector("#touch-controls");
  const emulatorBase = "https://vc64web.github.io/";
  const emulatorOrigin = new URL(emulatorBase).origin;
  const c64RomBase = "https://raw.githubusercontent.com/Pascual-Candel-Palazon/Pascuals-BASIC/main/bin/";

  function loadScript(source) {
    return new Promise((resolve, reject) => {
      const script = document.createElement("script");
      script.src = source;
      script.onload = resolve;
      script.onerror = () => reject(new Error(`Script konnte nicht geladen werden: ${source}`));
      document.head.append(script);
    });
  }

  async function loadEmulator() {
    if (!window.jQuery) await loadScript(`${emulatorBase}js/jquery-3.7.1.min.js`);
    if (!window.vc64web_player) await loadScript(`${emulatorBase}js/vc64web_player.js`);
  }

  function sendJoystickCommand(command) {
    const frame = document.querySelector("#vc64web");
    if (frame instanceof HTMLIFrameElement && frame.contentWindow !== null) {
      frame.contentWindow.postMessage(
        { cmd: "script", script: `emit_joystick_cmd("2${command}");` },
        emulatorOrigin,
      );
    }
  }

  if (touchControls instanceof HTMLElement) {
    for (const control of touchControls.querySelectorAll("button[data-press][data-release]")) {
      let pressed = false;
      const release = () => {
        if (!pressed) return;
        pressed = false;
        control.setAttribute("aria-pressed", "false");
        sendJoystickCommand(control.dataset.release);
      };

      control.addEventListener("pointerdown", (event) => {
        if (pressed) return;
        event.preventDefault();
        pressed = true;
        control.setPointerCapture(event.pointerId);
        control.setAttribute("aria-pressed", "true");
        sendJoystickCommand(control.dataset.press);
      });
      control.addEventListener("pointerup", release);
      control.addEventListener("pointercancel", release);
      control.addEventListener("lostpointercapture", release);
    }
  }

  async function launch() {
    launchButton.disabled = true;
    status.textContent = "C64-PROGRAMM UND EMULATOR WERDEN GELADEN";

    try {
      const [programResponse] = await Promise.all([
        fetch("./sinnhaltig-breakout.prg", { cache: "no-store" }),
        loadEmulator(),
      ]);
      if (!programResponse.ok) throw new Error(`PRG konnte nicht geladen werden (${programResponse.status})`);
      const program = new Uint8Array(await programResponse.arrayBuffer());
      const player = window.vc64web_player;
      let audioUnlockAttempted = false;
      const renderAudioState = player.render_current_audio_state.bind(player);
      player.render_current_audio_state = (state) => {
        renderAudioState(state);
        if (state === "suspended" && !audioUnlockAttempted) {
          const frame = document.querySelector("#vc64web");
          if (frame instanceof HTMLIFrameElement && frame.contentWindow !== null) {
            audioUnlockAttempted = true;
            frame.contentWindow.postMessage(
              { cmd: "script", script: "unlock_WebAudio();" },
              emulatorOrigin,
            );
          }
        }
      };
      player.vc64web_url = emulatorBase;
      player.samesite_file = {
        name: "sinnhaltig-breakout.prg",
        bin: program,
        basic_rom_url: `${c64RomBase}basic_c64.bin`,
        kernal_rom_url: `${c64RomBase}kernal_c64.bin`,
        charset_rom_url: `${c64RomBase}chargen.bin`,
      };

      const config = {
        touch: true,
        openROMS: "pascual",
        navbar: false,
        wide: true,
        border: 0.3,
        port2: true,
      };
      player.load(launchButton, encodeURIComponent(JSON.stringify(config)));
      const emulatorFrame = document.querySelector("#vc64web");
      if (emulatorFrame instanceof HTMLIFrameElement) {
        if (touchControls instanceof HTMLElement) touchControls.hidden = false;
        emulatorFrame.allow = "autoplay";
        emulatorFrame.tabIndex = 0;
        emulatorFrame.addEventListener("load", () => {
          emulatorFrame.focus({ preventScroll: true });
        }, { once: true });
        emulatorFrame.focus({ preventScroll: true });
      }
      status.textContent = "ECHTES C64-PRG · WIRD IM EMULATOR GESTARTET";
    } catch (error) {
      console.error("C64-Emulator konnte nicht gestartet werden.", error);
      status.textContent = "LADEN FEHLGESCHLAGEN · INTERNETVERBINDUNG PRÜFEN";
      launchButton.disabled = false;
    }
  }

  launchButton.addEventListener("click", launch);
})();

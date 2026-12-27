# Só no notebook: Wi-Fi (via NetworkManager do workstation.nix), Bluetooth,
# touchpad, tampa e brilho.
{ ... }:
{
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # O receptor 2.4 GHz do mouse (YJX-CHIP, a8a5:2255) declara as teclas de
  # brilho e, ao ser conectado, dispara uma rajada de "aumentar brilho" (285
  # eventos em 1 s). Um mouse não precisa delas: os códigos de Consumer
  # Brightness Increment/Decrement (0x0c006f/0x0c0070) passam a não gerar tecla.
  services.udev.extraHwdb = ''
    evdev:input:b0003vA8A5p2255*
     KEYBOARD_KEY_c006f=reserved
     KEYBOARD_KEY_c0070=reserved
  '';

  # Touchpad do ideapad 3 (antes comentado na config do Sway)
  services.libinput = {
    enable = true;
    touchpad = {
      tapping = true;
      naturalScrolling = true;
      disableWhileTyping = true;
      middleEmulation = true;
    };
  };

  # Fechar a tampa com o monitor externo ligado não suspende; o Sway desliga
  # o eDP-1 (bindswitch). Sem monitor externo, suspende normalmente.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchDocked = "ignore";
    HandleLidSwitchExternalPower = "suspend";
  };
}

{ pkgs, ... }:

{
  home.packages = with pkgs; [
    corefonts
    inter
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    nerd-fonts.iosevka
    nerd-fonts.jetbrains-mono
  ];

  fonts.fontconfig = {
    enable = true;
    # without these every app falls back to DejaVu
    defaultFonts = {
      sansSerif = [
        "Inter"
        "Noto Sans"
      ];
      serif = [ "Noto Serif" ];
      monospace = [ "JetBrainsMono Nerd Font" ];
      emoji = [ "Noto Color Emoji" ];
    };
    # tuned for a ~160ppi lcd: light hinting keeps letter shapes, subpixel adds sharpness
    antialiasing = true;
    hinting = "slight";
    subpixelRendering = "rgb";
  };
}

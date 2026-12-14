{ pkgs, ... }:
let
  # GE-Proton11-16 and 11-17 make EVE Online (app 8500) freeze right after login
  # (NVIDIA Xid 31 MMU faults from exefile.exe); 11-12 works. Keep 11-12 installed
  # next to the current GE-Proton and select it per game in Steam.
  # mkProtonBinDerivation turns `variants` into `src`/`toolName`, so override those.
  proton-ge-11-12 = pkgs.proton-ge-bin.overrideAttrs (finalAttrs: _: {
    version = "GE-Proton11-12";
    toolName = "${finalAttrs.version}-x86_64";
    # Name shown in Steam; distinct from a manually installed copy in compatibilitytools.d
    steamDisplayName = "GE-Proton11-12 (pinned)";
    src = pkgs.fetchzip {
      url = "https://github.com/GloriousEggroll/proton-ge-custom/releases/download/${finalAttrs.version}/${finalAttrs.version}-x86_64.tar.gz";
      hash = "sha256-i20g9lDz7bR0SXWmvHZHztN4m8AHkcD0/OVGSC4ZzI8=";
    };
  });
in
{
  hardware.graphics.enable32Bit = true;
  programs.steam = {
    enable = true;
    protontricks.enable = true;
    remotePlay.openFirewall = true;
    extraCompatPackages = [
      pkgs.proton-ge-bin # latest, shown as "GE-Proton"
      proton-ge-11-12
    ];
  };
}

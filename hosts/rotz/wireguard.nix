{
  lib,
  pkgs,
  secrets,
  ...
}:
let
  resolvectl = "${pkgs.systemd}/bin/resolvectl";
  # Links whose DNS default route riag0 took over, restored on down.
  state = "/run/wg-quick-riag0.dns-default-route";
in
{
  networking.wg-quick.interfaces = lib.mkMerge [
    secrets.wg-quick.interfaces

    ## riag0 as the only DNS default route while up
    # resolved has no "exclusive" flag: riag0's `~.` alone still leaves the
    # WiFi/LAN link as a second default route, so non-matching names would also
    # go to the local router. Under openresolv, `resolvconf -x` made riag0
    # exclusive; this restores that. Split routes (ringler.ch, ~mhnet.app on
    # tailscale0) are unaffected. NetworkManager may re-enable its link's
    # default route when it reapplies the connection (reconnect, DHCP renewal).
    # Only when the secrets define riag0: secrets.fake.nix (nix-cache-warm) has
    # none, and a bare riag0 fails wg-quick's key assertion.
    (lib.optionalAttrs (secrets.wg-quick.interfaces ? riag0) {
      riag0 = {
        postUp = ''
          : > ${state}
          for dev in /sys/class/net/*; do
            dev=''${dev##*/}
            [ "$dev" = riag0 ] && continue
            if ${resolvectl} default-route "$dev" 2>/dev/null | ${pkgs.gnugrep}/bin/grep -q ': yes$'; then
              echo "$dev" >> ${state}
              ${resolvectl} default-route "$dev" false
            fi
          done
        '';
        postDown = ''
          if [ -f ${state} ]; then
            while read -r dev; do
              ${resolvectl} default-route "$dev" true || true
            done < ${state}
            rm -f ${state}
          fi
        '';
      };
    })
  ];
}

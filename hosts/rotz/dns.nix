{ ... }:
{
  # Per-link DNS routing, needed for Headscale's split DNS (mhnet: docs/headscale.md).
  # With openresolv, riag0 (wg-quick, `resolvconf -x`) takes over resolv.conf
  # exclusively, and tailscale cannot do split DNS at all. With resolved:
  # - riag0 gets `~.` + ringler.ch (wg-quick calls systemd's resolvconf shim)
  # - tailscale0 gets `~mhnet.app` and the MagicDNS domain
  # and the more specific domain wins, regardless of which came up last.
  services.resolved.enable = true;
  networking.networkmanager.dns = "systemd-resolved";
}

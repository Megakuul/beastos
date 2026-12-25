{
  config,
  pkgs,
  ...
}: {
  networking = {
    hostName = "${config.beast.host}";
    networkmanager.enable = true;
    nameservers = [
      "8.8.8.8"
      "8.8.4.4"
      "1.1.1.1"
    ];
    firewall = {
      enable = true;
      trustedInterfaces = [
        "virbr0"
        "docker0"
      ];
      allowedTCPPorts = [
      ];
      allowedUDPPorts = [
      ];
    };
    nftables.enable = true;
  };

  # Per-link DNS: vibebender picks the systemd-resolved backend when it is
  # active and then only sends the VPN's own domain to the VPN nameservers
  # (split DNS). With plain resolvconf the VPN nameservers were put first for
  # every lookup, and a dropped tunnel left them behind as dead entries.
  services.resolved.enable = true;

  environment.systemPackages = with pkgs; [networkmanagerapplet];
}

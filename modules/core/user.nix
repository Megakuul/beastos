{
  config,
  pkgs,
  theme,
  inputs,
  ...
}: {
  home-manager = {
    backupFileExtension = "backup";
    overwriteBackup = true;
    useUserPackages = true;
    useGlobalPkgs = true;
    extraSpecialArgs = {
      inherit theme inputs;
      osConfig = config;
    };
    users.${config.beast.profile.username} = {
      imports = [./../home];
      home.username = "${config.beast.profile.username}";
      home.homeDirectory = "/home/${config.beast.profile.username}";
      home.stateVersion = "24.05";
      # Both track their development branch; the numbers differ around releases.
      home.enableNixpkgsReleaseCheck = false;
      programs.home-manager.enable = true;
    };
  };

  users.users.${config.beast.profile.username} = {
    isNormalUser = true;
    description = "${config.beast.profile.username}";
    extraGroups = [
      "networkmanager"
      "wheel"
      "input"
    ];
    shell = pkgs.fish;
  };
  nix.settings.allowed-users = ["${config.beast.profile.username}"];
}

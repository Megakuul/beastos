{pkgs, ...}: {
  home.packages = with pkgs; [
    # ArtCraft (Adobe-style + office)
    # FilmCraft, EffectCraft and DesignCraft aren't packaged yet.
    photocraft # Photoshop
    vectorcraft # Illustrator
    lightcraft # Lightroom
    pdfcraft # Acrobat
    wordcraft # Word
    gridcraft # Excel
    deckcraft # PowerPoint

    putty
    nwg-look # GTK theme and font settings
    swappy # annotate screenshots
    # multimedia
    gimp3-with-plugins
    obs-studio
    pavucontrol
    vlc
    kdePackages.kdenlive
    tenacity
    ksnip
    nautilus
    nautilus-python
    nautilus-open-any-terminal
    sushi
    loupe # image viewer
    peazip
    gvfs
    # right-click "Open in VSCodium" (upstream calls `code`)
    (code-nautilus.overrideAttrs (old: {
      postInstall =
        (old.postInstall or "")
        + ''
          substituteInPlace $out/share/nautilus-python/extensions/code-nautilus.py \
            --replace-fail "VSCODE = 'code'" "VSCODE = 'codium'" \
            --replace-fail "VSCODENAME = 'Code'" "VSCODENAME = 'VSCodium'"
        '';
    }))
    zenity
    webcord

    gnome-calculator

    # password
    # bitwarden-desktop
    # _1password-gui

    # utility
    gnome-disk-utility
    resources # system monitor; memory and CPU summed per application

    # analysis
    ghidra
    wireshark
    kdePackages.kleopatra

    # virtualisation
    osinfo-db
    osinfo-db-tools
    virt-manager
    tigervnc

    # remotemanagement tooling
    remmina
  ];
}

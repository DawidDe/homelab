{
  pkgs,
  ...
}:

{
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    # ── Core / System ────────────────────────────────────────
    bash
    bash-completion
    fastfetch
    git
    htop
    nano
    screen
    sudo

    # ── Desktop / Window Manager ─────────────────────────────
    greetd
    gtk3
    gtk4
    hyprlauncher
    hyprpolkitagent
    hyprshot
    kitty
    quickshell
    wayscriber

    # ── Browsers / Productivity ──────────────────────────────
    antigravity
    brave-origin
    drawio
    libreoffice
    superfile
    vscode-fhs
    vscodium

    # ── Development / Programming ────────────────────────────
    age
    age-plugin-yubikey
    bruno
    cargo
    ffmpeg
    github-cli
    gitleaks
    #jdk21
    jdk25
    libopus
    nodejs
    nodejs_22
    python314
    rpi-imager
    ruff
    rustc
    rustup
    sops
    uv

    # ── Kubernetes / Infrastructure ──────────────────────────
    cilium-cli
    fluxcd
    incus
    kubectl
    kubelogin-oidc
    omnictl
    opentofu
    remmina
    sshm
    talosctl

    # ── Android / Waydroid ───────────────────────────────────
    android-tools
    waydroid
    waydroid-helper
    waydroid-nftables

    # ── Communication ────────────────────────────────────────
    fluxer-canary-bin
    signal-desktop
    vesktop

    # ── Media / Creative ─────────────────────────────────────
    #davinci-resolve
    kicad
    obs-studio
    spotify
    vlc

    # ── Gaming ───────────────────────────────────────────────
    bs-manager
    heroic
    modrinth-app
    satisfactorymodmanager
    steam

    # ── Security / VPN / Passwords ───────────────────────────
    openvpn
    pangolin-cli
    piper
    proton-vpn-cli
    yubioath-flutter

    # ── Local LLM ────────────────────────────────────────────
    llama-cpp-vulkan
  ];

  programs.obs-studio = {
    enableVirtualCamera = true;
  };
}

{
  config,
  ...
}:

{
  users.users.rustfs = {
    isSystemUser = true;
    group = "rustfs";
  };
  users.groups.rustfs = {};

  systemd.tmpfiles.rules = [
    "d /mnt/pool/rustfs 0750 rustfs rustfs"
  ];

  sops.secrets."rustfs-env" = {
    sopsFile = ../../secrets/rustfs.env;
    format = "dotenv";

    owner = "rustfs";
    group = "rustfs";
  };

  services.rustfs = {
    enable = true;
    user = "rustfs";
    group = "rustfs";
    environmentFile = config.sops.secrets.rustfs-env.path;
    settings = {
      RUSTFS_VOLUMES = "/mnt/pool/rustfs";
      RUSTFS_ADDRESS = ":9000";
      RUSTFS_CONSOLE_ENABLE = "true";
      RUSTFS_CONSOLE_ADDRESS = ":9001";
      RUSTFS_BROWSER_REDIRECT_URL = "https://rustfs.dawidde.de";

      # OIDC Settings
      RUSTFS_IDENTITY_OPENID_ENABLE = "on";
      RUSTFS_IDENTITY_OPENID_SCOPES = "openid,profile,email,groups";
      RUSTFS_IDENTITY_OPENID_REDIRECT_URI_DYNAMIC = "off";
      RUSTFS_IDENTITY_OPENID_DISPLAY_NAME = "Pocket-ID";
      RUSTFS_IDENTITY_OPENID_GROUPS_CLAIM = "groups";
      RUSTFS_IDENTITY_OPENID_EMAIL_CLAIM = "email";
      RUSTFS_IDENTITY_OPENID_USERNAME_CLAIM = "preferred_username";
    };
  };
}

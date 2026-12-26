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
    };
  };
}

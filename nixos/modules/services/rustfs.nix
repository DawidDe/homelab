{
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

  services.rustfs = {
    enable = true;
    user = "rustfs";
    group = "rustfs";
    settings = {
      RUSTFS_VOLUMES = "/mnt/pool/rustfs";
    };
  };
}

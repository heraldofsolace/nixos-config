{
  blazar.utils.backup = {
    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        # Off-site copy on Backblaze B2. restic encrypts on this machine before anything is uploaded (AES-256 with a
        # key derived from the repository password), so B2 only ever stores ciphertext; B2's own server-side
        # encryption is a second layer under keys Backblaze holds. TLS protects the upload.
        #
        # Switched on by the secret itself: the job exists once `restic-b2-env` is in secrets/keys.yaml (key names
        # are plaintext in a sops file), so the host keeps evaluating and activating until then. Create it with
        #   sops secrets/keys.yaml     # add:  restic-b2-env: "AWS_ACCESS_KEY_ID=<keyID>\nAWS_SECRET_ACCESS_KEY=<applicationKey>\n"
        hasB2 = lib.hasInfix "\nrestic-b2-env:" (builtins.readFile ../../../secrets/keys.yaml);
        # The cluster number in the key ID (005...) names the endpoint: 005 is us-east-005. The bucket page shows it.
        endpoint = "s3.us-east-005.backblazeb2.com";
        bucket = "aniket-miranda-restic";
        b2Repository = "s3:${endpoint}/${bucket}/miranda";
        # Same retention idea as the local repo, but short: B2 storage is billed per GB-month.
        b2Keep = [
          "--keep-daily 2"
          "--keep-weekly 1"
          "--keep-monthly 1"
        ];
        local = config.services.restic.backups.miranda;
      in
      {
        sops.secrets.restic-repo-password = {
          key = "restic-repo-password";
          sopsFile = ../../../secrets/keys.yaml;
        };

        services.restic.backups.miranda = {
          # The local repository protects against accidental deletion and corruption, not against losing the
          # machine; restic-copy-b2 below sends every snapshot off-site once the B2 secret exists.
          repository = "/var/backups/restic-repo";
          passwordFile = config.sops.secrets.restic-repo-password.path;
          initialize = true;

          paths = [
            # config.php (with its encryption keys) lives alongside the data
            # here, so the whole directory - not just data/ - is needed for
            # a working restore.
            "/var/lib/nextcloud"
            "/var/backups/postgres-dump"
          ];

          # The unit runs as root, which is not a PostgreSQL role, so connect as postgres (postgresql.nix lets local
          # connections in with `trust`). `nextcloud-occ` is a wrapper in the system profile only, not on the
          # unit's PATH, hence the store path. Both used to fail, so the local repository was never created.
          backupPrepareCommand = ''
            mkdir -p /var/backups/postgres-dump
            ${config.services.postgresql.package}/bin/pg_dumpall -U postgres > /var/backups/postgres-dump/dump.sql
            ${config.services.nextcloud.occ}/bin/nextcloud-occ maintenance:mode --on
          '';
          backupCleanupCommand = ''
            ${config.services.nextcloud.occ}/bin/nextcloud-occ maintenance:mode --off
          '';

          timerConfig = {
            OnCalendar = "08:00";
            Persistent = true;
          };

          pruneOpts = [
            "--keep-daily 7"
            "--keep-weekly 4"
            "--keep-monthly 6"
          ];
        };

        environment.systemPackages = [ pkgs.restic ];

        # After each local backup, copy its snapshots to B2. Copying (instead of a second `backup` run) keeps
        # Nextcloud's maintenance mode to the fast local run and uploads exactly the snapshots that were verified
        # locally. The B2 repository is created with the local repository's chunker parameters so identical data
        # deduplicates. The first run uploads everything and can take hours.
        sops.secrets.restic-b2-env = lib.mkIf hasB2 {
          key = "restic-b2-env";
          sopsFile = ../../../secrets/keys.yaml;
        };
        systemd.services.restic-backups-miranda.onSuccess = lib.mkIf hasB2 [ "restic-copy-b2.service" ];
        systemd.services.restic-copy-b2 = lib.mkIf hasB2 {
          description = "Copy restic snapshots to Backblaze B2 and prune them there";
          path = [ pkgs.restic ];
          environment = {
            RESTIC_REPOSITORY = b2Repository;
            RESTIC_PASSWORD_FILE = local.passwordFile;
            RESTIC_FROM_REPOSITORY = local.repository;
            RESTIC_FROM_PASSWORD_FILE = local.passwordFile;
            # Without HOME or XDG_CACHE_HOME restic runs uncached, which makes every B2 listing slower.
            RESTIC_CACHE_DIR = "/var/cache/restic-copy-b2";
          };
          serviceConfig = {
            Type = "oneshot";
            EnvironmentFile = config.sops.secrets.restic-b2-env.path;
            CacheDirectory = "restic-copy-b2";
            TimeoutStartSec = "infinity";
            Nice = 10;
            IOSchedulingClass = "idle";
          };
          script = ''
            # `--no-lock`: taking a lock writes to B2, so a full account (storage cap) made this check fail and the
            # script then tried to `init` an existing repository, hiding the real error.
            restic cat config --no-lock >/dev/null 2>&1 || restic init --copy-chunker-params
            restic copy
            restic forget --prune ${lib.concatStringsSep " " b2Keep}
            restic check
          '';
        };
      };
  };
}

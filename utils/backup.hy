#!/usr/bin/env hy
(import argparse)
(import configparser [ConfigParser])
(import datetime [datetime])
(import subprocess)
(import os)

(setv parser (argparse.ArgumentParser))
(parser.add_argument "group" :type str)
(setv args (parser.parse_args))

(defn set-restic-env []
  (let [cfg (ConfigParser)
        _ (cfg.read "/root/.config/secret.ini")]
    (setv (get os.environ "AWS_ACCESS_KEY_ID") (cfg.get "SECRET" "AWS_ACCESS_KEY_ID"))
    (setv (get os.environ "AWS_SECRET_ACCESS_KEY") (cfg.get "SECRET" "AWS_SECRET_ACCESS_KEY"))
    (setv (get os.environ "RESTIC_REPOSITORY") (cfg.get "SECRET" "RESTIC_REPOSITORY"))
    (setv (get os.environ "RESTIC_PASSWORD") (cfg.get "SECRET" "RESTIC_PASSWORD"))))

(setv PARENT-DATASET "tank/data"
      SNAP-TAG (.strftime (datetime.now) "backup_%Y%m%d%H%M"))

(defn run-cmd [cmd]
  (print f">>> 执行: {cmd}")
  (subprocess.run cmd :check True))

(defn backup-generic [ds host repo-name]
  (if (os.path.exists ds)
      (do
        (print f">>> 正在备份普通目录： {ds}")
        (run-cmd ["/root/.guix-arch/profile/bin/restic" "backup" ds
                  "--host" host
                  "--tag" repo-name]))
      (print f"!!! 快照目录不存在: {ds}")))

(defn backup-stdin [ds host repo-name stdin-cmd]
  (os.chdir ds)
  (print f">>> 正在备份从 stdin 备份： {stdin-cmd}")
  (run-cmd (+ ["/root/.guix-arch/profile/bin/restic" "backup"
               "--host" host
               "--tag" repo-name
               "--stdin-from-command" "--"]
              stdin-cmd)))

(defn backup-basefox []
  (print f">>> 创建 ZFS 快照: {SNAP-TAG}")
  (run-cmd ["zfs" "snapshot" "-r" f"{PARENT-DATASET}@{SNAP-TAG}"])

  (for [i ["/tank/continuwuity"
           "/tank/continuwuity/media"
           "/tank/forgejo"
           "/tank/ntfy"
           "/tank/voidauth"
           "/tank/hedgedoc/postgres18"
           "/tank/hedgedoc/uploads"
           ]]
    (let [ds f"{i}/.zfs/snapshot/{SNAP-TAG}"]
      (backup-generic ds "basefox" (cut i 6 (len i)))))
  (print ">>> 备份任务完成。"))

(defn backup-mastfox []
  (backup-stdin "/root/mastodon" "mastfox" "mastodon-backup"
                ["sh" "-c" "/usr/bin/docker-compose exec -T db pg_dumpall -U postgres"])

  (os.chdir "/var/lib/maddy")
  (run-cmd ["sqlite3" "imapsql.db" ".backup 'backup.sqlite'"])
  (backup-generic "/var/lib/maddy" "mastfox" "maddy-backup")
  (os.remove "backup.sqlite")

  (os.chdir "/root/foxhole/data")
  (run-cmd ["sqlite3" "database.db" ".backup 'backup.sqlite'"])
  (backup-generic "/root/foxhole/data" "mastfox" "foxhole-backup")
  (os.remove "backup.sqlite")
  )

(defn backup-pifox []
  (setv (get os.environ "HTTP_PROXY") "http://127.0.0.1:10809")
  (setv (get os.environ "HTTPS_PROXY") "http://127.0.0.1:10809")
  (setv (get os.environ "PATH")
        (+ "/root/.guix-arch/profile/bin" ":" (get os.environ "PATH")))
  (backup-stdin
    "/home/southfox/miniflux" "pifox" "miniflux-backup"
    ["sh" "-c"
     (+ "sudo -u southfox "
        "PATH=/home/southfox/.guix-home/profile/bin:$PATH "
        "/home/southfox/.guix-home/profile/bin/podman-compose "
        "exec -T db pg_dumpall -U miniflux")])

  (os.chdir "/home/southfox/readeck")
  (run-cmd ["sqlite3" "data/data/db.sqlite3" ".backup 'data/data/backup.sqlite'"])
  (backup-generic "/home/southfox/readeck" "pifox" "readeck-backup")
  (os.remove "data/data/backup.sqlite")

  (os.chdir "/home/southfox/vaultwarden")
  (run-cmd ["sqlite3" "vw-data/db.sqlite3" ".backup 'vw-data/backup.sqlite'"])
  (backup-generic "/home/southfox/vaultwarden" "pifox" "vaultwarden-backup")
  (os.remove "vw-data/backup.sqlite"))

(set-restic-env)
(when (= args.group "mastfox")
  (backup-mastfox))
(when (= args.group "basefox")
  (backup-basefox))
(when (= args.group "pifox")
  (backup-pifox))

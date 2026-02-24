#!/usr/bin/env hy
(import argparse)
(import configparser [ConfigParser])
(import datetime [datetime])
(import subprocess)
(import os)

(setv parser (argparse.ArgumentParser))
(parser.add_argument "group" :type str)
(setv args (parser.parse_args))

(defn backup-mastfox []
  (os.chdir "/root/mastodon")
  (let [now (datetime.now)
        now-str (now.isoformat)
        backup-file-name (+ "mstd-backup-" now-str ".dump")]
    (subprocess.run f"docker compose exec db pg_dumpall -U postgres > {backup-file-name}"
                    :shell True
                    :check True)
    (subprocess.run f"rclone copy ./{backup-file-name} backup:/fox-echo -c"
                    :shell True
                    :check True)
    (os.remove backup-file-name)))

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

(defn backup-stdin [stdin-cmd host tag repo-name]
  (print f">>> 正在备份从 stdin 备份： {stdin-cmd}")
  (run-cmd (+ ["/root/.guix-arch/profile/bin/restic" "backup" "--stdin"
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

(when (= args.group "mastfox") (backup-mastfox))
(when (= args.group "basefox")
  (set-restic-env)
  (backup-basefox))

(use-modules (arch overlay)
             (arch accounts)
             (arch services)
             (arch shepherd)
             (arch web)
             (fox services)
             (fox packages misc)
             (fox packages binary)
             (fox packages networking)
             (fox packages web)
             (fox template)
             (gnu services)
             (gnu services web)
             (gnu packages)
             (gnu packages dns)
             (guix gexp)
             (ice-9 format)
             (ice-9 popen)
             (ice-9 rdelim)
             (ice-9 textual-ports)
             ;; (guix store)
             ;; (guix profiles)
             ;; (guix scripts package)
             )

(load "common.scm")

(define %arch-base-packages
  (list
   ;; vps2arch import
   "base"
   "linux"
   "lvm2"
   "openssh"
   "reflector"
   "vi"
   "vim"
   "nss"
   "grub"
   "efibootmgr"
   ;; guix deps
   "git"
   "wget"
   "which"
   ;; something something...
   "sudo"
   "hyfetch"
   "htop"
   "tmux"
   "mosh"
   "fuse2"
   "iftop"
   "tar"
   "unzip"
   "hy"
   "python-requests"
   "ripgrep"
   "dust"
   ))

(define %arch-de-things
  (append
   (list
    "hyprland"
    "hyprlock"
    "hyprpaper"
    "waybar"
    "libnotify"
    "dunst"
    "kitty"
    "cliphist"
    "grim"
    "slurp"
    "brightnessctl"

    "noto-fonts-cjk"
    "ttf-nerd-fonts-symbols"
    "ttf-nerd-fonts-symbols-mono"
    "otf-libertinus"
    )))

(define %arch-misc
  (list
   "firefox"

   "mpv"
   "sdcv"
   "offlineimap"
   "fd"
   "poppler"
   "ffmpegthumbnailer"
   "mediainfo"
   "libvips"
   "imagemagick"

   "fcitx5"
   "fcitx5-rime"
   ))

(define arch-packages
  (append
   %arch-base-packages
   (if touchable-machine?
       (append
        %arch-de-things
        %arch-misc)
       (list "rclone"))
   (append
    (if den-machine?
        (list "fprintd")
        '())
    (if pc-group?
        (list "kmonad")
        '()))
   ))


(define %arch-base-services
  (list
   (simple-service 'base-arch-file
                   arch-files-service-type
                   (list
                    `("usr/bin/bleed-edge" ,(local-file "files/bin/bleed-edge.hy" #:recursive? #t))))
   (simple-service 'base-arch-package
                   arch-pacman-sync-service-type
                   arch-packages)))

(define renew-cert-job
  (shepherd-timer
   '(renew-cert)
   #~(calendar-event #:days-of-month '(1) #:hours '(1) #:minutes '(0))
   (list "certbot" "renew" "--nginx")))

(define backup-job
  (shepherd-timer
   '(backup)
   #~(calendar-event #:hours '(5) #:minutes '(0))
   #~(#$(string-append %arch-profile "/profile/bin/hy")
         "/usr/bin/infra-backup" #$(gethostname))))

(define (otd-files-service)
  (simple-service
   'otd-arch-file
   arch-files-service-type
   (list
    `("usr/lib/modprobe.d/99-opentabletdriver.conf"
      ,(file-append opentabletdriver-bin "/usr/lib/modprobe.d/99-opentabletdriver.conf"))
    `("usr/lib/modules-load.d/opentabletdriver.conf"
      ,(file-append opentabletdriver-bin "/usr/lib/modules-load.d/opentabletdriver.conf"))
    `("usr/lib/udev/rules.d/70-opentabletdriver.rules"
      ,(file-append opentabletdriver-bin "/usr/lib/udev/rules.d/70-opentabletdriver.rules"))
    `("usr/share/libinput/30-vendor-opentabletdriver.quirks"
      ,(file-append opentabletdriver-bin "/usr/share/libinput/30-vendor-opentabletdriver.quirks")))))

(define (infra-backup-services)
  (list
   (simple-service 'backup-package
                   arch-profile-service-type
                   (append (list restic-bin)
                           (specifications->packages
                            (list "python-hy" "sqlite"))))
   (simple-service 'backup-file-service
                   arch-files-service-type
                   (list
                    `("usr/bin/infra-backup" ,(local-file "utils/backup.hy" #:recursive? #t))))
   (simple-service 'backup-secret
                   fox-template-deploy-service-type
                   (list (fox-template-configuration
                          (secret '("AWS_ACCESS_KEY_ID" "AWS_SECRET_ACCESS_KEY"
                                    "RESTIC_REPOSITORY" "RESTIC_PASSWORD")))))
   (simple-service 'backup-timer
                   arch-shepherd-service-type
                   (list backup-job))))

(define (arch-services)
  (cond (touchable-machine?
         (append
          (if pc-group?
              (list
               (simple-service 'uinput-group-setup arch-sync-service-type
                               #~(begin
                                   (define (group-exists? group)
                                     (catch 'system-error
                                       (lambda () (if (getgrnam group) #t #f))
                                       (lambda (key . args) #f)))
                                   (unless (group-exists? "uinput")
                                     (system* "groupadd" "-r" "uinput"))
                                   (let ((user #$(getenv "SUDO_USER")))
                                     (when user
                                       (system* "usermod" "-aG" "input" user)
                                       (system* "usermod" "-aG" "uinput" user)))))
               (simple-service 'uinput-udev-rules arch-files-service-type
                               (list
                                `("etc/udev/rules.d/99-uinput.rules"
                                  ,(plain-file "99-uinput.rules"
                                               "KERNEL==\"uinput\", GROUP=\"uinput\", MODE=\"0660\", OPTIONS+=\"static_node=uinput\"")))))
              '())
          (list
           (service
            arch-account-deploy-service-type
            (list (arch-account-configuration
                   (name (getenv "SUDO_USER") )
                   (shell "zsh")))))
          (if (not work-machine?)
              (list (otd-files-service))
              '())
          (if den-machine?
              (list
               (simple-service 'den-arch-file
                               arch-files-service-type
                               (list
                                `("usr/lib64/libfprint-2.so.2.0.0"
                                  ,(file-append libfprint-focaltech "/usr/lib64/libfprint-2.so.2.0.0"))
                                `("usr/lib64/libfprint-2.so.2"
                                  ,(file-append libfprint-focaltech "/usr/lib64/libfprint-2.so.2"))
                                `("usr/lib64/libfprint-2.so"
                                  ,(file-append libfprint-focaltech "/usr/lib64/libfprint-2.so")))))
              '())))
        ((equal? "basefox" (gethostname))
         (append
          (list
           (service arch-account-deploy-service-type
                    (list (arch-account-configuration
                           (name (getenv "SUDO_USER") )
                           (shell "zsh"))))
           (simple-service 'server-timer
                           arch-shepherd-service-type
                           (list renew-cert-job
                                 (shepherd-service
                                  (documentation "Start guix publish")
                                  (provision '(guix-publish))
                                  (start #~(make-forkexec-constructor
                                            (list "/var/guix/profiles/per-user/root/current-guix/bin/guix" "publish"
                                                  "--user=nobody" "--cache=/tank/guix-publish"
                                                  "--port=18007" "--ttl=1m" "--cache-bypass-threshold=500M")))
                                  (stop #~(make-kill-destructor))
                                  (auto-start? #t))))
           (simple-service 'babashka-file-service
                           arch-files-service-type
                           (list
                            `("usr/bin/bb" ,(file-append babashka-bin "/bin/bb"))
                            `("usr/bin/register-site" ,(local-file "files/infra/register-site.bb" #:recursive? #t))))
           (simple-service 'sudoers-file-ensure arch-sync-service-type
                           #~(begin
                               (let ((sudo-file "/etc/sudoers.d/register-site"))
                                 (with-output-to-file sudo-file
                                   (lambda ()
                                     (display "ALL ALL=(ALL) NOPASSWD: /usr/bin/register-site")))
                                 (chmod sudo-file #o440)
                                 (chown sudo-file 0 0)))))
          (infra-backup-services)))
        ((equal? "mastfox" (gethostname))
         (append
          (list
           (service arch-files-service-type
                    (list
                     `("etc/systemd/system/maddy.service"
                       ,(file-append maddy-bin "/etc/systemd/system/maddy.service"))
                     `("etc/systemd/system/multi-user.target.wants/maddy.service"
                       ,(file-append maddy-bin "/etc/systemd/system/maddy.service"))))
           (simple-service 'maddy-config-ensure arch-sync-service-type
                           #~(begin
                               (define (user-exists? user)
                                 (catch #t
                                   (lambda ()
                                     (if (getpwnam user) #t #f))
                                   (lambda (key . args)
                                     #f)))
                               (unless (user-exists? "maddy")
                                 (system* "useradd" "-mrU" "-s" "/sbin/nologin" "-d" "/var/lib/maddy" "maddy"))
                               (system* "setfacl" "-R" "-m" "u:maddy:rX" "/etc/letsencrypt/live" "/etc/letsencrypt/archive")
                               (system* "systemctl" "daemon-reload")
                               (system* "systemctl" "start" "maddy")))
           (simple-service 'server-timer
                           arch-shepherd-service-type
                           (list renew-cert-job)))
          (infra-backup-services)))
        ((equal? "alifox" (gethostname))
         (list
          (service
           fox-template-deploy-service-type
           (list (fox-template-configuration
                  (secret '("ANKI_CONNECT_ENDPOINT" "ANKI_CONNECT_KEY")))))
          (service arch-files-service-type
                   (list
                    `("usr/bin/cron-task" ,(local-file "utils/cron_task.hy" #:recursive? #t))))
          (simple-service
           'server-timer
           arch-shepherd-service-type
           (list (shepherd-timer
                  '(sync-anki)
                  #~(calendar-event #:minutes (iota 4 0 15))
                  #~(#$(string-append %arch-profile "/files/usr/bin/cron-task") "sync-anki"))))))
        (else '())))

(define (profile-podman-up)
  '(list "guix"
    "shell" "-p" "/root/.guix-arch/profile"
    "--"
    "podman" "compose" "up" "--force-recreate"))

;; TODO make sure template deploy after pacman sync not rely on append order
(cond ((equal? "pifox" (gethostname))
       (build-arch-drv
        (append
         (list
          (simple-service 'pi-extre-packages arch-profile-service-type
                          (specifications->packages (list "python" "python-hy" "python-requests"
                                                          "podman" "podman-compose")))
          (service
           fox-template-deploy-service-type
           (fox-template-configuration
            (template (list `(,(local-file "files/smartdns/smartdns.conf")
                              "/etc/smartdns/smartdns.conf")))))
          (service arch-files-service-type
                   (list
                    `("etc/smartdns/china-list" ,dnsmasq-china-list-smartdns)))
          (service
           arch-account-deploy-service-type
           (list (arch-account-configuration
                  (name (getenv "SUDO_USER") )
                  (shell "zsh"))))
          (service foreign-nginx-service-type
                   (nginx-configuration
                    (inherit (nginx-configuration))
                    (nginx nginx-fox)))
          (simple-service 'pi-nginx foreign-nginx-service-type
                          (list
                           (default-proxy-service '("hole.pi.foxnet.internal" "hole.pi.foxnet.znet") "8081")
                           (default-proxy-service '("library.pi.foxnet.internal" "library.pi.foxnet.znet") "8083")
                           (default-proxy-service '("rslsync.pi.foxnet.internal" "rslsync.pi.foxnet.znet") "8089")
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("blog.southfox.me"))
                            (root "")
                            (locations
                             (list
                              (nginx-location-configuration
                               (uri (string-append "/"))
                               (body '("set_real_ip_from 0.0.0.0/0;"
                                       "real_ip_header X-Forwarded-For;"
                                       "root /var/www/blog;"))))))
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("aria2.pi.foxnet.internal" "aria2.pi.foxnet.znet"))
                            (root "/var/www/aria2"))
                           (default-proxy-service '("aria2-rpc.pi.foxnet.internal" "aria2-rpc.pi.foxnet.znet") "6800")
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("anki.southfox.gay"))
                            (root "")
                            (index '())
                            (locations
                             (list
                              (nginx-location-configuration
                               (uri "/")
                               (body `("proxy_pass http://127.0.0.1:10880;"
                                       "proxy_set_header Host $host;"
                                       "set_real_ip_from 0.0.0.0/0;"
                                       "proxy_set_header X-Real-IP $remote_addr;"
                                       "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                       "proxy_redirect off;"
                                       "proxy_http_version 1.1;"
                                       "proxy_set_header   Upgrade         $http_upgrade;"
                                       "proxy_set_header   Connection      \"upgrade\";"
                                       "client_max_body_size 10M;"))))))
                           (let ((pi-webhook-path (get-env "PI_WEBHOOK_PATH")))
                             (nginx-server-configuration
                              (listen '("80"))
                              (server-name '("pi-webhook.southfox.me"))
                              (root "")
                              (index '())
                              (locations
                               (list
                                (nginx-location-configuration
                                 (uri (string-append "~ ^/" pi-webhook-path "/(.*)$"))
                                 (body `(,(string-append "rewrite ^/" pi-webhook-path "/(.*)$ /hooks/$1 break;")
                                         "proxy_pass http://127.0.0.1:8082;"
                                         "proxy_set_header Host $host;"
                                         "proxy_set_header X-Real-IP $remote_addr;"
                                         "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                         "proxy_set_header X-Forwarded-Proto $scheme;")))))))
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("woods.southfox.me"))
                            (root "")
                            (index '())
                            (locations
                             (list
                              (nginx-location-configuration
                               (uri "/")
                               (body `("proxy_pass http://127.0.0.1:8080;"
                                       "proxy_set_header Host $host;"
                                       "set_real_ip_from 0.0.0.0/0;"
                                       "proxy_set_header X-Real-IP $remote_addr;"
                                       "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                       "proxy_redirect off;"
                                       "proxy_http_version 1.1;"
                                       "proxy_set_header   Upgrade         $http_upgrade;"
                                       "proxy_set_header   Connection      \"upgrade\";"
                                       "client_max_body_size 10M;"))))))
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("rss.southfox.gay"))
                            (root "")
                            (index '())
                            (locations
                             (list
                              (nginx-location-configuration
                               (uri "/")
                               (body `("proxy_pass http://127.0.0.1:8084;"
                                       "set_real_ip_from 0.0.0.0/0;"
                                       "real_ip_header X-Forwarded-For;"
                                       "proxy_set_header Host $host;"
                                       "proxy_set_header X-Real-IP $remote_addr;"
                                       "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                       "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("readit.southfox.gay"))
                            (root "")
                            (index '())
                            (locations
                             (list
                              (nginx-location-configuration
                               (uri "/")
                               (body `("proxy_pass http://127.0.0.1:8085;"
                                       "set_real_ip_from 0.0.0.0/0;"
                                       "real_ip_header X-Forwarded-For;"
                                       "client_max_body_size 50M;"
                                       "proxy_set_header Host $host;"
                                       "proxy_set_header X-Real-IP $remote_addr;"
                                       "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                       "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("search.southfox.gay"))
                            (root "")
                            (index '())
                            (locations
                             (list
                              (nginx-location-configuration
                               (uri "/")
                               (body `("proxy_pass http://127.0.0.1:8086;"
                                       "set_real_ip_from 0.0.0.0/0;"
                                       "real_ip_header X-Forwarded-For;"
                                       "proxy_set_header Host $host;"
                                       "access_log off;"
                                       "proxy_set_header X-Real-IP $remote_addr;"
                                       "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                       "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                           (nginx-server-configuration
                            (listen '("80"))
                            (server-name '("vault.southfox.gay"))
                            (root "")
                            (index '())
                            (locations
                             (list
                              (nginx-location-configuration
                               (uri "/")
                               (body `("proxy_pass http://127.0.0.1:8087;"
                                       "set_real_ip_from 0.0.0.0/0;"
                                       "real_ip_header X-Forwarded-For;"
                                       "proxy_set_header Host $host;"
                                       "proxy_http_version 1.1;"
                                       "proxy_set_header   Upgrade         $http_upgrade;"
                                       "proxy_set_header   Connection      \"upgrade\";"
                                       "proxy_set_header X-Real-IP $remote_addr;"
                                       "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                       "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                           ))
          (simple-service 'pi-shepherd-type arch-shepherd-service-type
                          (list
                           (shepherd-service
                            (documentation "Start zerotier")
                            (provision '(zerotier))
                            (start #~(make-forkexec-constructor
                                      (list #$(file-append zerotier "/sbin/zerotier-one"))))
                            (stop #~(make-kill-destructor))
                            (auto-start? #t))
                           (shepherd-service
                            (documentation "Start sing-box daemon")
                            (provision '(sing-box))
                            (start #~(make-forkexec-constructor
                                      (list #$(file-append sing-box-bin "/bin/sing-box")
                                            "run" "-C" "/etc/sing-box/conf")))
                            (stop #~(make-kill-destructor))
                            (auto-start? #t))
                           (shepherd-service
                            (documentation "Start pihole")
                            (provision '(pihole))
                            (start #~(make-forkexec-constructor
                                      #$(profile-podman-up)
                                      #:directory
                                      (string-append #$(getenv "SUDO_HOME") "/pihole")))
                            (stop #~(make-kill-destructor))
                            (auto-start? #t))
                           (shepherd-service
                            (documentation "Start cloudflared")
                            (provision '(cloudflared))
                            (respawn-limit ''(5 . 60))
                            (respawn-delay 10)
                            (start #~(make-forkexec-constructor
                                      (list #$(file-append cloudflared "/bin/cloudflared")
                                            "tunnel" "run"
                                            "--protocol" "http2"
                                            "--token" #$(get-env "CLOUDFLARED_TUNNEL_TOKEN"))))
                            (stop #~(make-kill-destructor))
                            (auto-start? #t))
                           (shepherd-service
                            (documentation "Start smartdns")
                            (provision '(smartdns))
                            (start #~(make-forkexec-constructor
                                      (list #$(file-append smartdns "/sbin/smartdns") "-f")))
                            (stop #~(make-kill-destructor))
                            (auto-start? #t)))))
         (infra-backup-services))))
      ((equal? "deck" (getenv "SUDO_USER"))
       (build-arch-drv
        (list
         (simple-service 'deck-shepherd-type arch-shepherd-service-type
                         (list
                          (shepherd-service
                           (documentation "Start SSH daemon")
                           (provision '(sshd))
                           (start #~(make-forkexec-constructor
                                     (list "/usr/sbin/sshd" "-D")))
                           (stop #~(make-kill-destructor))
                           (auto-start? #t))
                          (shepherd-service
                           (documentation "Start zerotier")
                           (provision '(zerotier))
                           (start #~(make-forkexec-constructor
                                     (list #$(file-append zerotier "/sbin/zerotier-one"))))
                           (stop #~(make-kill-destructor))
                           (auto-start? #t))
                          (shepherd-service
                           (documentation "Start sing-box daemon")
                           (provision '(sing-box))
                           (respawn-limit ''(5 . 60))
                           (respawn-delay 10)
                           (start #~(make-forkexec-constructor
                                     (list #$(file-append sing-box-bin "/bin/sing-box")
                                           "run" "-C" "/home/drift-bottle/sing-box/conf")))
                           (stop #~(make-kill-destructor))
                           (auto-start? #t)))))))
      (else (build-arch-drv (append (arch-services) %arch-base-services))))


;; (define %arch-profile
;;   (string-append %profile-directory "/arch-profile"))

;; (with-store
;;  %store
;;  (delete-matching-generations %store %arch-profile #f))

(define-module (machines base)
  #:use-module (fox machine)
  #:use-module (fox services)
  #:use-module (fox template)
  #:use-module (arch services)
  #:use-module (arch shepherd)
  #:use-module (arch overlay)
  #:use-module (arch accounts)
  #:use-module (arch web)
  #:use-module (gnu services)
  #:use-module (gnu home services)
  #:use-module (gnu home services shells)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (fox packages misc)
  #:use-module (fox packages binary)
  #:use-module (fox packages window-management)
  #:use-module (fox packages wow-addons)
  #:use-module (fox packages python-zyx)
  #:export (base-home base desktop desktop-pc desktop-otd desktop-mail server-backup
            renew-cert-job backup-job otd-files-service infra-backup-services))

(primitive-load "conditions.scm")

(define %arch-base-packages
  (list "base" "linux" "lvm2" "openssh" "reflector" "vim" "nss" "grub" "efibootmgr"
        "git" "wget" "which" "sudo" "hyfetch" "htop" "tmux" "mosh" "fuse2" "iftop"
        "tar" "unzip" "hy" "python-requests" "ripgrep" "dust"))

(define %arch-de-things
  (list "hyprland" "hyprlock" "hyprpaper" "waybar" "libnotify" "dunst" "kitty" "cliphist"
        "grim" "slurp" "brightnessctl" "noto-fonts-cjk" "ttf-nerd-fonts-symbols"
        "ttf-nerd-fonts-symbols-mono" "otf-libertinus" "ttc-iosevka-etoile" "ttc-iosevka-ss17"))

(define %arch-misc
  (list "firefox" "mpv" "sdcv" "offlineimap" "fd" "poppler" "ffmpegthumbnailer"
        "mediainfo" "libvips" "imagemagick" "fcitx5" "fcitx5-rime"))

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
                           (specifications->packages (list "python-hy" "sqlite"))))
   (simple-service 'backup-file-service
                   arch-files-service-type
                   (list `("usr/bin/infra-backup" ,(fox-file "utils/backup.hy" #:recursive? #t))))
   (simple-service 'backup-secret
                   fox-template-deploy-service-type
                   (list (fox-template-configuration
                          (secret '("AWS_ACCESS_KEY_ID" "AWS_SECRET_ACCESS_KEY"
                                    "RESTIC_REPOSITORY" "RESTIC_PASSWORD")))))
   (simple-service 'backup-timer
                   arch-shepherd-service-type
                   (list backup-job))))

(define-base-machine base-home
  (home
    (packages '("atuin-bin" "fennel" "fzf" "glibc-locales" "zellij-bin"
                "guile-next" "guile-hoot" "guile-goblins" "qlot"
                "zsh" "zsh-completions" "zsh-autosuggestions" "zsh-syntax-highlighting"))
    (services (list (service oh-my-zsh-service-type)
                    (service home-zsh-service-type
                             (home-zsh-configuration
                              (zshrc (list (eval-file "files/zshrc")))))))
    (files `((".config/zellij/config.kdl" ,(eval-file "files/zellij.kdl"))
             (".local/bin/flk" ,(fox-file "files/bin/flk.sh" #:recursive? #t))))))

(define-base-machine base
  (extends base-home)
  (foreign
    (packages %arch-base-packages)
    (services (list (simple-service 'base-foreign-file arch-files-service-type
                                    (list `("usr/bin/bleed-edge"
                                            ,(fox-file "files/bin/bleed-edge.hy" #:recursive? #t))))
                    (simple-service 'base-foreign-package arch-pacman-sync-service-type
                                    %arch-base-packages)))))

(define-base-machine desktop
  (extends base)
  (foreign
    (packages (append %arch-de-things %arch-misc))
    (services (list (service arch-account-deploy-service-type
                             (list (arch-account-configuration
                                    (name (getenv "SUDO_USER"))
                                    (shell "zsh"))))))))

(define-base-machine desktop-pc
  (extends desktop)
  (home
    (packages '("anki-bin" "nyxt-bin" "v2rayn-bin" "yay-bin" "sing-box-bin"
                "kanata-bin" "rimerc-zrm" "haunt" "python-brotab" "emacs-ewm"))
    (files `((".config/hypr/hyprland.lua" ,(fennel-compile (eval-file "files/hypr/hyprland.fnl")))
             (".config/hypr/hyprlock.conf" ,(eval-file "files/hypr/hyprlock.conf"))
             (".config/hypr/hyprpaper.conf" ,(fox-file "files/hypr/hyprpaper.conf"))
             (".config/nyxt/config.lisp" ,(fox-file "files/nyxt.lisp"))
             (".config/kitty/kitty.conf" ,(fox-file "files/kitty.conf"))
             (".local/bin/chill-player" ,(fox-file "files/bin/chill-player.hy" #:recursive? #t))
             (".local/bin/update-wallpaper" ,(fox-file "files/bin/update-wallpaper.hy" #:recursive? #t))
             (".local/bin/literature-clock" ,(fox-file "files/bin/literature-clock.hy" #:recursive? #t))
             (".config/offlineimap/config" ,(fox-file "files/mail/offlineimaprc"))
             (".config/fcitx5/config" ,(fox-file "files/fcitx5/config"))
             (".config/fcitx5/profile" ,(fox-file "files/fcitx5/profile"))
             (".config/fcitx5/conf/keyboard.conf" ,(fox-file "files/fcitx5/conf/keyboard.conf"))
             (".config/fcitx5/conf/notifications.conf" ,(fox-file "files/fcitx5/conf/notifications.conf"))
             (".local/share/Anki2/addons21/my_tts/__init__.py" ,(plain-file "tts_init.py" "import hy\nfrom . import tts"))
             (".local/share/Anki2/addons21/my_tts/tts.hy" ,(fox-file "files/anki/tts.hy"))
             (".config/waybar/config.jsonc" ,(fox-file "files/waybar/config.jsonc"))
             (".config/waybar/style.css" ,(fox-file "files/waybar/style.css"))
             (".config/kanata/config.kbd" ,(fox-file "files/kanata.kbd"))
             (".mozilla/native-messaging-hosts/brotab_mediator.json" ,(eval-file "files/brotab_mediator.json"))))
    (services (list (simple-service 'rime-config-deploy home-activation-service-type
                                    #~(begin
                                        (system* "mkdir" "-p" #$(string-append (getenv "HOME") "/.local/share/fcitx5"))
                                        (system* "cp" "-r"
                                                 #$(string-append (getenv "HOME") "/.guix-home/profile/share/fctix5/rime")
                                                 #$(string-append (getenv "HOME") "/.local/share/fcitx5/")))))))
  (foreign
    (services (list (simple-service
                     'ewm-session arch-files-service-type
                     (list
                      `("usr/local/share/wayland-sessions/ewm.desktop"
                        ,(mixed-text-file
                          "ewm.desktop"
                          "[Desktop Entry]\n"
                          "Name=Emacs Wayland Manager\n"
                          "Comment=Emacs Wayland Manager\n"
                          "Exec=env EWM_MODULE_PATH="
                          emacs-ewm "/lib/libewm_core.so"
                          " /usr/bin/emacs -L "
                          emacs-ewm "/share/emacs/site-lisp/ewm-"
                          (package-version emacs-ewm)
                          " --fg-daemon -l ewm -f ewm-start-module\n"
                          "Type=Application\n"
                          "DesktopNames=ewm\n"))))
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
                                                    "KERNEL==\"uinput\", GROUP=\"uinput\", MODE=\"0660\", OPTIONS+=\"static_node=uinput\""))))))))

(define-base-machine desktop-otd
  (home
    (packages '("opentabletdriver-bin" "mu"))
    (services (list (simple-service 'otd-shepherd home-shepherd-service-type
                                    (list
                                     (shepherd-service
                                      (documentation "Start otd")
                                      (provision '(otd))
                                      (start #~(make-forkexec-constructor
                                                (list #$(file-append opentabletdriver-bin "/bin/otd-daemon"))
                                                #:environment-variables
                                                (append (default-environment-variables)
                                                        '("DISPLAY=:1"))))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #f)))))))
  (foreign
    (services (list (otd-files-service)))))

(define-base-machine desktop-mail
  (home
    (services (list (simple-service 'my-timer home-shepherd-service-type
                                    (list (shepherd-timer
                                           '(update-mail)
                                           #~(calendar-event #:minutes (iota 3 0 20))
                                           #~("offlineimap"))))))))

(define-base-machine server-backup
  (foreign
    (services (infra-backup-services))))

(define-module (machines basefox)
  #:use-module (machines base)
  #:use-module (fox machine)
  #:use-module (fox services)
  #:use-module (fox template)
  #:use-module (arch services)
  #:use-module (arch shepherd)
  #:use-module (arch overlay)
  #:use-module (arch accounts)
  #:use-module (gnu services)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages)
  #:use-module (guix gexp)
  #:use-module (fox packages misc)
  #:use-module (fox packages binary)
  #:export (basefox))

(define-machine basefox
  (extends base server-backup)
  (home
    (packages '("podman" "podman-compose"))
    (podman-apps '(forgejo ntfy continuwuity voidauth hedgedoc es nextcloud))
    (services (list (simple-service 'base-shepherd home-shepherd-service-type
                                    (list
                                     (shepherd-service
                                      (documentation "Start podman-service")
                                      (provision '(podman-service))
                                      (start #~(make-forkexec-constructor
                                                '("podman" "system" "service"
                                                  "--time=0" "unix:///run/user/1000/podman.sock")))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t)))))))
  (foreign
    (services (list (service arch-account-deploy-service-type
                             (list (arch-account-configuration
                                    (name (getenv "SUDO_USER"))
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
                                     `("usr/bin/register-site" ,(fox-file "files/infra/register-site.bb" #:recursive? #t))))
                    (simple-service 'sudoers-file-ensure arch-sync-service-type
                                    #~(begin
                                        (let ((sudo-file "/etc/sudoers.d/register-site"))
                                          (with-output-to-file sudo-file
                                            (lambda ()
                                              (display "ALL ALL=(ALL) NOPASSWD: /usr/bin/register-site")))
                                          (chmod sudo-file #o440)
                                          (chown sudo-file 0 0))))))))

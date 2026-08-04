(define-module (machines mastfox)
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
  #:export (mastfox))

(define-machine mastfox
  (extends base server-backup)
  (foreign
    (services (list (service arch-files-service-type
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
                                    (list renew-cert-job))))))

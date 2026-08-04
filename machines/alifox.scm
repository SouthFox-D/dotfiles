(define-module (machines alifox)
  #:use-module (machines base)
  #:use-module (fox machine)
  #:use-module (fox services)
  #:use-module (fox template)
  #:use-module (arch services)
  #:use-module (arch shepherd)
  #:use-module (arch overlay)
  #:use-module (gnu services)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages)
  #:use-module (guix gexp)
  #:export (alifox))

(define-machine alifox
  (extends base)
  (foreign
    (secrets '("ANKI_CONNECT_ENDPOINT" "ANKI_CONNECT_KEY"))
    (services (list (service arch-files-service-type
                             (list
                              `("usr/bin/cron-task" ,(fox-file "utils/cron_task.hy" #:recursive? #t))))
                    (simple-service 'server-timer
                                    arch-shepherd-service-type
                                    (list (shepherd-timer
                                           '(sync-anki)
                                           #~(calendar-event #:minutes (iota 4 0 15))
                                           #~(#$(string-append %arch-profile "/files/usr/bin/cron-task") "sync-anki"))))))))

(define-module (machines deck)
  #:use-module (fox machine)
  #:use-module (arch services)
  #:use-module (arch shepherd)
  #:use-module (gnu services)
  #:use-module (gnu home services)
  #:use-module (gnu packages)
  #:use-module (guix gexp)
  #:use-module (fox packages binary)
  #:use-module (fox packages networking)
  #:use-module (fox packages wow-addons)
  #:export (deck))

(define-machine deck
  (home
   (files `(("BN/World of Warcraft/_forever_/Interface/AddOns"
             ,(directory-union "AddOns" (list consoleport immersion)))
            ("BN/World of Warcraft/_retail_/Interface/AddOns"
             ,(directory-union "AddOns" (list consoleport immersion))))))
  (foreign
    (packages '())
    (services (list (simple-service 'deck-shepherd arch-shepherd-service-type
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
                                      (auto-start? #t))))))))

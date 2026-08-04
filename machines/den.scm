(define-module (machines den)
  #:use-module (machines base)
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
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages)
  #:use-module (guix gexp)
  #:use-module (fox packages misc)
  #:use-module (fox packages binary)
  #:use-module (fox packages wow-addons)
  #:use-module (fox packages python-zyx)
  #:export (den))

(define-machine den
  (extends desktop-pc desktop-otd desktop-mail)
  (foreign
    (packages '("fprintd"))
    (services (list (simple-service 'den-foreign-file arch-files-service-type
                                    (list
                                     `("usr/lib64/libfprint-2.so.2.0.0"
                                       ,(file-append libfprint-focaltech "/usr/lib64/libfprint-2.so.2.0.0"))
                                     `("usr/lib64/libfprint-2.so.2"
                                       ,(file-append libfprint-focaltech "/usr/lib64/libfprint-2.so.2"))
                                     `("usr/lib64/libfprint-2.so"
                                       ,(file-append libfprint-focaltech "/usr/lib64/libfprint-2.so"))))))))

(define-module (machines txfox)
  #:use-module (machines base)
  #:use-module (fox machine)
  #:use-module (fox services)
  #:use-module (arch services)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (txfox))

(define-machine txfox
  (extends base))

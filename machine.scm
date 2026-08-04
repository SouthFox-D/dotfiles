(define %repo-root
  (let ((f (current-filename)))
    (if f (dirname f) (getcwd))))

(set! %load-path (cons (string-append %repo-root "/modules") %load-path))
(set! %load-path (cons %repo-root %load-path))

(use-modules (ice-9 ftw)
             (fox machine)
             (srfi srfi-13))

(primitive-load "conditions.scm")

(resolve-interface '(machines base))

(define current-machine-module-name
  (list 'machines current-machine-name))

(resolve-interface current-machine-module-name)

(define mc
  (module-ref (resolve-module current-machine-module-name) current-machine-name))

(define (standalone-script?)
  (string-suffix? "machine.scm" (car (command-line))))

(if (standalone-script?)
    (begin
      (->foreign-build mc)
      (exit 0))
    (->home-environment mc))

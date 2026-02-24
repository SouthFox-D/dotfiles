(use-modules (guix discovery)
             (gnu packages)
             (guix packages)
             (ice-9 popen))

(define fox-packages
  (fold-packages
   (lambda (pkg lst)
     (if (assoc-ref (package-properties pkg) 'skip-ci-build)
         lst
         (cons pkg lst)))
   '()
   (scheme-modules "modules")))

(define (build-command package)
  (pk (string-join `("guix" "build" "-L" "modules" ,(package-name package)) " ")))

(map (lambda (package)
       (let ((port (open-output-pipe (build-command package))))
         (if (not (eqv? 0 (status:exit-val (close-pipe port))))
             (error "Something wrong"))))
     fox-packages)

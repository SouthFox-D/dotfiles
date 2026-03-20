(use-modules (guix store)
             (guix packages)
             (guix derivations)
             (guix discovery)
             (guix status)
             (guix ui)
             (gnu packages)
             (ice-9 ftw)
             (srfi srfi-1))

(let ((module-dir (string-append (getcwd) "/modules")))
  (set! %load-path (cons module-dir %load-path)))

(define fox-packages
  (fold-packages
   (lambda (pkg lst)
     (if (assoc-ref (package-properties pkg) 'skip-ci-build)
         lst
         (cons pkg lst)))
   '()
   (scheme-modules "modules")))

(define (run-build)
  (with-store
   %store
   (build-derivations
    %store
    (map (lambda (p)
           (pk 'package p)
           (run-with-store %store (package->derivation p)))
         fox-packages))))

(run-build)

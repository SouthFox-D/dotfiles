(let ((module-dir (string-append (getcwd) "/modules"))
      (repo-root (getcwd)))
  (set! %load-path (cons module-dir %load-path))
  (set! %load-path (cons repo-root %load-path)))

(use-modules (srfi srfi-37)
             (srfi srfi-1)
             (ice-9 match)
             (ice-9 ftw)
             (fox machine)
             (gnu services)
             (guix gexp))

(primitive-load "conditions.scm")

(define %machine-base-dir (make-parameter (getcwd)))

(define (ensure-machine-load-path!)
  (let ((base (%machine-base-dir)))
    (unless (member base %load-path)
      (set! %load-path (cons base %load-path)))))

(define (load-machine-module name)
  (ensure-machine-load-path!)
  (let ((mod-name (list 'machines name)))
    (resolve-interface mod-name)))

(define (machine-module-files)
  (scandir (string-append (%machine-base-dir) "/machines")
           (lambda (f)
             (string-suffix? ".scm" f))))

(define (load-current-machine)
  (load-machine-module 'base)
  (load-machine-module current-machine-name))

(define (enable-dry-get-env!)
  (let ((dry (lambda (env-key) (string-append "<" env-key ">"))))
    (module-define! (resolve-module '(fox services)) 'get-env dry)))

(define (load-all-machines)
  (enable-dry-get-env!)
  (for-each (lambda (f)
              (let ((name (string->symbol (substring f 0 (- (string-length f) 4)))))
                (load-machine-module name)))
            (machine-module-files)))

(define (show-help)
  (format #t "\
Usage: guix repl [REPL-OPTIONS...] utils/machine.scm [--] [OPTION] LAYER ACTION [-- CONTAINER-CMD]
       guix repl [REPL-OPTIONS...] utils/machine.scm [--] [OPTION] ACTION [NAME]

Note: use `--` before script options so that guix repl does not interpret them.
      Example: guix repl utils/machine.scm -- --machine-dir=/path list

Layers:
  home                 Guix Home (user-level)
  system               System-level (Arch/foreign)

Actions (per-layer):
  reconfigure          Build and activate
  build                Build without activating
  container            Run in container (home only)
  extension-graph      Emit service extension graph (home only)
  shepherd-graph       Emit shepherd service graph (home only)
  list-generations     List generations (home only)
  roll-back            Roll back to previous generation (home only)

Cross-layer Actions:
  reconfigure          Reconfigure all layers (home then system)
  build                Build all layers without activating
  list                 List all defined machines
  describe [NAME]      Show resolved config for NAME (default: current)

Options:
  --machine-dir=DIR    Parent directory containing machines/ subdirectory
                       (default: current directory)

Options passed through to guix home (place after `--`):
  -L, --load-path=DIR  Add DIR to package module path
  --substitute-urls=URLS
  -n, --dry-run        Don't actually build
  --cores=N
  -v, --verbosity=LEVEL
  -h, --help           Show this help
"))

(define %machine-options
  (list (option '(#\h "help") #f #f
                (lambda args (show-help) (exit 0)))))

(define (parse-args args)
  (define (positional? arg) (not (string-prefix? "-" arg)))
  (let loop ((args (cdr args))
             (positionals '())
             (pass-through '()))
    (match args
      (() (values (reverse positionals) (reverse pass-through)))
      (("--" . rest) (values (reverse positionals) (append (reverse pass-through) rest)))
      ((arg . rest)
       (cond
        ((string-prefix? "--machine-dir=" arg)
         (%machine-base-dir (substring arg 14 (string-length arg)))
         (loop rest positionals pass-through))
        ((positional? arg)
         (loop rest (cons arg positionals) pass-through))
        (else
         (loop rest positionals (cons arg pass-through))))))))

(define (guix-bin)
  (or (getenv "GUIX")
      (string-append (getenv "HOME")
                     "/.config/guix/current/bin/guix")))

(define (perform-home-action action opts)
  (let* ((action-str (symbol->string action))
         (args (append (list "home" action-str "machine.scm" "-L" "modules")
                       opts))
         (status (apply system* (guix-bin) args)))
    (unless (eqv? 0 (status:exit-val status))
      (format (current-error-port) "guix home ~a failed~%" action)
      (exit 1))))

(define current-machine-module-name
  (list 'machines current-machine-name))

(define (current-machine-config)
  (load-current-machine)
  (module-ref (resolve-module current-machine-module-name) current-machine-name))

(define (perform-system-action action)
  (let ((mc (current-machine-config)))
    (case action
      ((reconfigure) (->foreign-build mc))
      ((build)       (->foreign-build-only mc)))))

(define (perform-cross-layer action opts)
  (case action
    ((reconfigure)
     (format #t "==> Home~%")
     (perform-home-action 'reconfigure opts)
     (format #t "==> System~%")
     (perform-system-action 'reconfigure))
    ((build)
     (format #t "==> Home~%")
     (perform-home-action 'build opts)
     (format #t "==> System~%")
     (perform-system-action 'build))))

(define (all-machines)
  (let* ((base-mod (resolve-module '(machines base)))
         (base-machines
          (filter machine-config?
                  (map (lambda (sym)
                         (module-ref base-mod sym))
                       (module-map (lambda (sym var) sym) base-mod)))))
    (append
     base-machines
     (append-map
      (lambda (f)
        (let* ((base-name (string->symbol (substring f 0 (- (string-length f) 4))))
               (mod-name (list 'machines base-name))
               (mod (resolve-module mod-name)))
          (filter machine-config?
                  (map (lambda (sym)
                         (module-ref mod sym))
                       (module-map (lambda (sym var) sym) mod)))))
      (machine-module-files)))))

(define (concrete-machines)
  (filter (lambda (mc)
            (not (machine-config-abstract? mc)))
          (all-machines)))

(define (find-machine name)
  (or (find (lambda (mc) (eq? (machine-config-name mc) name))
            (all-machines))
      (error "unknown machine" name)))

(define (list-machines)
  (format #t "Defined machines:~%")
  (for-each (lambda (name) (format #t "  ~a~%" name))
            (sort (map machine-config-name (concrete-machines))
                  (lambda (a b) (string<? (symbol->string a)
                                          (symbol->string b))))))

(define (service->name s)
  "Return a readable name for a service record (or other object)."
  (if (service? s)
      (symbol->string (service-type-name (service-kind s)))
      (format #f "~a" s)))

(define (file-like->brief f)
  "Return a short description of a file-like object F."
  (cond ((local-file? f)
         (format #f "#<local-file ~a>" (local-file-file f)))
        ((plain-file? f)
         (format #f "#<plain-file ~a>" (plain-file-name f)))
        ((scheme-file? f)
         (format #f "#<scheme-file ~a>" (scheme-file-name f)))
        ((computed-file? f)
         (format #f "#<computed-file ~a>" (computed-file-name f)))
        ((file-append? f)
         (format #f "#<file-append ~a>" (file-append-base f)))
        (else
         (format #f "~a" f))))

(define (display-service-list services)
  (if (null? services)
      (format #t "  (none)~%")
      (for-each (lambda (s)
                  (format #t "    ~a~%" (service->name s)))
                services)))

(define (file-entry->file entry)
  "Extract the file-like object from a file entry.
Entries may be (target . file-like) pairs or (target file-like) lists."
  (if (and (pair? entry)
           (pair? (cdr entry))
           (null? (cddr entry)))
      (cadr entry)
      (cdr entry)))

(define (display-file-mapping files)
  (if (null? files)
      (format #t "  (none)~%")
      (for-each (lambda (f)
                  (format #t "    ~a -> ~a~%"
                          (car f)
                          (file-like->brief (file-entry->file f))))
                files)))

(define (describe-machine mc)
  (let ((resolved (resolve-machine mc)))
    (format #t "Machine: ~a~%" (machine-config-name resolved))
    (format #t "Extends: ~a~%" (map machine-config-name (machine-config-extends resolved)))
    (let ((h (machine-config-home resolved)))
      (format #t "~%── Home ──~%")
      (format #t "Packages: ~a~%" (home-config-packages h))
      (format #t "Services:~%")
      (display-service-list (home-config-services h))
      (format #t "Files:~%")
      (display-file-mapping (home-config-files h))
      (format #t "Podman apps: ~a~%" (home-config-podman-apps h)))
    (let ((f (machine-config-foreign resolved)))
      (format #t "~%── System ──~%")
      (format #t "Packages: ~a~%" (foreign-config-packages f))
      (format #t "Services:~%")
      (display-service-list (foreign-config-services f))
      (format #t "Files:~%")
      (display-file-mapping (foreign-config-files f))
      (format #t "Secrets: ~a~%" (foreign-config-secrets f))
      (format #t "Templates:~%")
      (display-file-mapping (foreign-config-templates f)))))

(define %layers '(home system))
(define %layer-actions '(reconfigure build container extension-graph
                          shepherd-graph list-generations roll-back))
(define %cross-actions '(reconfigure build))

(define (machine . args)
  (define-values (positionals opts) (parse-args args))
  (match positionals
    (("help")
     (show-help) (exit 0))
    (("list")
     (load-all-machines)
     (list-machines))
    (("describe")
     (describe-machine (current-machine-config)))
    (("describe" name)
     (load-all-machines)
     (describe-machine (find-machine (string->symbol name))))
    (("home" action-str . extra)
     (let ((action (string->symbol action-str)))
       (perform-home-action action opts)))
    (("system" action-str . extra)
     (let ((action (string->symbol action-str)))
       (perform-system-action action)))
    ((action-str . extra)
     (let ((action (string->symbol action-str)))
       (unless (memq action %cross-actions)
         (format (current-error-port) "~a: unknown action~%" action-str)
         (exit 1))
       (case action
         ((reconfigure build)
          (perform-cross-layer action opts))
         (else
          (format (current-error-port) "~a: unknown action~%" action-str)
          (exit 1)))))
    (()
     (show-help) (exit 1))))

(apply machine (command-line))

(define-module (fox machine)
  #:use-module (guix records)
  #:use-module (guix gexp)
  #:use-module (gnu packages)
  #:use-module (gnu home)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu services)
  #:use-module (arch overlay)
  #:use-module (arch services)
  #:use-module (arch shepherd)
  #:use-module (fox services)
  #:use-module (fox template)
  #:use-module (srfi srfi-1)
  #:use-module (ice-9 match)
  #:export (home-config
            home-config?
            home-config-packages
            home-config-services
            home-config-files
            home-config-podman-apps

            foreign-config
            foreign-config?
            foreign-config-packages
            foreign-config-services
            foreign-config-files
            foreign-config-secrets
            foreign-config-templates

            machine-config
            machine-config?
            machine-config-name
            machine-config-abstract?
            machine-config-extends
            machine-config-home
            machine-config-foreign

            define-machine
            define-base-machine
            resolve-machine

            ->home-environment
            ->foreign-build
            ->foreign-build-only
            compose-podman-services
            fox-file))

(define %repo-root
  (let ((f (current-filename)))
    (if f
        (let ((this-file (canonicalize-path f)))
          (let loop ((dir (dirname f)))
            (let ((candidate (string-append dir "/machine.scm")))
              (if (and (file-exists? candidate)
                       (not (string=? (canonicalize-path candidate) this-file)))
                  dir
                  (let ((parent (dirname dir)))
                    (if (string=? parent dir)
                        (getcwd)
                        (loop parent)))))))
        (getcwd))))

(define* (fox-file path #:key (recursive? #f))
  (let ((abs-path (string-append %repo-root "/" path)))
    (if recursive?
        (local-file abs-path #:recursive? recursive?)
        (local-file abs-path))))

(define-record-type* <home-config>
  home-config make-home-config
  home-config?
  (packages    home-config-packages    (default '()))
  (services    home-config-services    (default '()))
  (files       home-config-files       (default '()))
  (podman-apps home-config-podman-apps (default '())))

(define-record-type* <foreign-config>
  foreign-config make-foreign-config
  foreign-config?
  (packages  foreign-config-packages  (default '()))
  (services  foreign-config-services  (default '()))
  (files     foreign-config-files     (default '()))
  (secrets   foreign-config-secrets   (default '()))
  (templates foreign-config-templates (default '())))

(define-record-type* <machine-config>
  machine-config make-machine-config
  machine-config?
  (name      machine-config-name      (default #f))
  (abstract? machine-config-abstract? (default #f))
  (extends   machine-config-extends   (default '()))
  (home      machine-config-home      (default (home-config)))
  (foreign   machine-config-foreign   (default (foreign-config))))

(define-syntax define-machine
  (syntax-rules (extends)
    ((_ machine-id (extends parent ...) rest ...)
     (define machine-id
       (%build-machine-config machine-id #f (parent ...) rest ...)))
    ((_ machine-id rest ...)
     (define machine-id
       (%build-machine-config machine-id #f () rest ...)))))

(define-syntax define-base-machine
  (syntax-rules (extends)
    ((_ machine-id (extends parent ...) rest ...)
     (define machine-id
       (%build-machine-config machine-id #t (parent ...) rest ...)))
    ((_ machine-id rest ...)
     (define machine-id
       (%build-machine-config machine-id #t () rest ...)))))

(define-syntax %build-machine-config
  (syntax-rules (home foreign)
    ((_ machine-id abstract-val (parents ...) (home hclause ...) (foreign fclause ...))
     (machine-config (name 'machine-id)
                     (abstract? abstract-val)
                     (extends (list parents ...))
                     (home (home-config hclause ...))
                     (foreign (foreign-config fclause ...))))
    ((_ machine-id abstract-val (parents ...) (home hclause ...))
     (machine-config (name 'machine-id)
                     (abstract? abstract-val)
                     (extends (list parents ...))
                     (home (home-config hclause ...))))
    ((_ machine-id abstract-val (parents ...) (foreign fclause ...))
     (machine-config (name 'machine-id)
                     (abstract? abstract-val)
                     (extends (list parents ...))
                     (foreign (foreign-config fclause ...))))
    ((_ machine-id abstract-val (parents ...))
     (machine-config (name 'machine-id)
                     (abstract? abstract-val)
                     (extends (list parents ...))))))

(define (resolve-machine mc)
  (let* ((parents (map resolve-machine (machine-config-extends mc)))
         (merged  (fold merge-machine mc parents)))
    merged))

(define (merge-machine parent child)
  (machine-config
    (name      (machine-config-name child))
    (abstract? (machine-config-abstract? child))
    (extends   (machine-config-extends child))
    (home      (merge-home (machine-config-home parent)
                           (machine-config-home child)))
    (foreign   (merge-foreign (machine-config-foreign parent)
                              (machine-config-foreign child)))))

(define (dedup-by-key key-proc lst)
  (let loop ((seen '())
             (result '())
             (remaining (reverse lst)))
    (if (null? remaining)
        result
        (let* ((item (car remaining))
               (key (key-proc item)))
          (if (member key seen)
              (loop seen result (cdr remaining))
              (loop (cons key seen) (cons item result) (cdr remaining)))))))


(define (service-type-name-sym s)
  (service-type-name (service-kind s)))

(define (merge-home parent child)
  (home-config
    (packages    (delete-duplicates (append (home-config-packages parent)
                                            (home-config-packages child))))
    (services    (dedup-by-key service-type-name-sym (append (home-config-services parent)
                                                             (home-config-services child))))
    (files       (dedup-by-key car (append (home-config-files parent)
                                           (home-config-files child))))
    (podman-apps (delete-duplicates (append (home-config-podman-apps parent)
                                            (home-config-podman-apps child))
                                    eq?))))

(define (merge-foreign parent child)
  (foreign-config
    (packages  (delete-duplicates (append (foreign-config-packages parent)
                                          (foreign-config-packages child))))
    (services  (dedup-by-key service-type-name-sym (append (foreign-config-services parent)
                                                           (foreign-config-services child))))
    (files     (dedup-by-key car (append (foreign-config-files parent)
                                         (foreign-config-files child))))
    (secrets   (delete-duplicates (append (foreign-config-secrets parent)
                                          (foreign-config-secrets child))
                                  string=?))
    (templates (dedup-by-key car (append (foreign-config-templates parent)
                                         (foreign-config-templates child))))))

(define (profile-podman-up)
  `(list
    ,(string-append (getenv "HOME") "/.guix-home/profile/bin/" "podman")
    "compose" "up" "--force-recreate"))

(define (compose-podman-services apps)
  (let loop ((remaining apps)
             (files '())
             (shepherds '()))
    (if (null? remaining)
        (list files shepherds)
        (let* ((app-sym  (car remaining))
               (app-name (symbol->string app-sym))
               (app-dir  (string-append (getenv "HOME") "/" app-name))
               (src-path (string-append "files/infra/" app-name "/container-compose.yml")))
          (loop (cdr remaining)
                (cons `(,(string-append app-name "/container-compose.yml") ,(fox-file src-path))
                      files)
                (cons (shepherd-service
                       (documentation (string-append "Start " app-name))
                       (provision (list app-sym))
                       (start #~(make-forkexec-constructor
                                 #$(profile-podman-up)
                                 #:directory #$app-dir))
                       (stop #~(make-kill-destructor))
                       (auto-start? #t))
                      shepherds))))))

(define (->home-environment mc)
  (let* ((resolved (resolve-machine mc))
         (h (machine-config-home resolved))
         (podman (compose-podman-services (home-config-podman-apps h))))
    (home-environment
     (packages (specifications->packages (home-config-packages h)))
     (services (append (home-config-services h)
                       (list (service home-files-service-type
                                      (append (home-config-files h) (car podman))))
                       (if (not (null? (cadr podman)))
                           (list (simple-service 'podman-apps home-shepherd-service-type (cadr podman)))
                           '()))))))

(define (->foreign-build mc)
  (let* ((resolved (resolve-machine mc))
         (f (machine-config-foreign resolved))
         (all-services
          (append (foreign-config-services f)
                  (if (not (null? (foreign-config-files f)))
                      (list (service arch-files-service-type
                                     (foreign-config-files f)))
                      '())
                  (if (or (not (null? (foreign-config-secrets f)))
                          (not (null? (foreign-config-templates f))))
                      (list (service fox-template-deploy-service-type
                                     (fox-template-configuration
                                      (secret (foreign-config-secrets f))
                                      (template (foreign-config-templates f)))))
                      '()))))
    (build-arch-drv all-services)))

(define (->foreign-build-only mc)
  "Like ->foreign-build but skip sync/activate (build + symlink switch only)."
  (let* ((resolved (resolve-machine mc))
         (f (machine-config-foreign resolved))
         (all-services
          (append (foreign-config-services f)
                  (if (not (null? (foreign-config-files f)))
                      (list (service arch-files-service-type
                                     (foreign-config-files f)))
                      '())
                  (if (or (not (null? (foreign-config-secrets f)))
                          (not (null? (foreign-config-templates f))))
                      (list (service fox-template-deploy-service-type
                                     (fox-template-configuration
                                      (secret (foreign-config-secrets f))
                                      (template (foreign-config-templates f)))))
                      '()))))
    (build-arch-drv-only all-services)))

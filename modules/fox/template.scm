(define-module (fox template)
  #:use-module (arch services)
  #:use-module (guix gexp)
  #:use-module (gnu packages)
  #:use-module (gnu home services)
  #:use-module (guix build-system copy)
  #:use-module (guix modules)
  #:use-module (guix records)
  #:use-module (gnu services)
  #:use-module (srfi srfi-1)
  #:use-module (fox machine)
  #:export (fox-template-deploy-service-type
            fox-template-configuration))



(define-record-type* <fox-template-configuration>
  fox-template-configuration make-fox-template-configuration
  fox-template-configuration?
  (secret fox-template-configuration-secret
          (default '()))
  (template fox-template-configuration-template
            (default '())))

(define (compute-template-entry config)
  (with-imported-modules
   (source-module-closure '((ice-9 popen)
                            (ice-9 rdelim)
                            (ice-9 textual-ports)
                            (fox services)))
   #~(begin
       (use-modules (ice-9 popen)
                    (ice-9 rdelim)
                    (ice-9 textual-ports)
                    (fox services))

       (define (secret-put env-key-list)
         (let ((secret-path "/root/.config/secret.ini"))
           (when (file-exists? secret-path)
             (delete-file secret-path))
           (call-with-output-file secret-path
             (lambda (port)
               (format port "[SECRET]")
               (newline port)
               (for-each (lambda (env-key)
                           (format port "~a=~a" env-key
                                   (get-env env-key))
                           (newline port))
                         env-key-list)))))

       (define (template-put template-file store-path)
         (let ((result-string (eval-template-file template-file)))
           (unless (file-exists? (dirname store-path))
             (mkdir (dirname store-path)))
           (if (file-exists? store-path)
               (rename-file store-path (string-append store-path ".bak")))
           (call-with-output-file store-path
             (lambda (port)
               (put-string port result-string)))))

       (define secret-list '#$@(fox-template-configuration-secret config))
       (define file-list (list #$@(map (lambda (entry)
                                         #~(cons #$(car entry) #$(cdr entry)))
                                       (fox-template-configuration-template config))))

       (secret-put secret-list)
       (for-each
        (lambda (f)
          (template-put (cdr f) (car f)))
        file-list))))

(define fox-template-deploy-service-type
  (service-type (name 'fox-template-deploy)
                (extensions
                 (list (service-extension
                        arch-sync-service-type
                        compute-template-entry)
                       (service-extension
                        arch-files-service-type
                        (lambda (_)
                          (list `("usr/bin/cf-ky"
                                  ,(fox-file  "utils/cf-kv.hy" #:recursive? #t)))))))
                (compose concatenate)
                (extend (lambda (config extra-configs)
                          (fox-template-configuration
                           (secret (append (fox-template-configuration-secret config)
                                           (map (lambda (c) (fox-template-configuration-secret c)) extra-configs)))
                           (template (remove null? (append (fox-template-configuration-template config)
                                                          (map (lambda (c) (fox-template-configuration-template c)) extra-configs)))))))
                (default-value (fox-template-configuration))
                (description "Run gexps on sync")))

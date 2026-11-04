(define-module (fox packages lisp-zyx)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix build-system copy)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages lisp)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages certs))

(define-public qlot
  (package
    (name "qlot")
    (version "1.8.4")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/fukamachi/qlot/releases/download/"
             version "/qlot-" version ".tar.gz"))
       (sha256
        (base32 "1x0gnn4f8ixydcsfchvx97dc9wljhw29llfha1ijzcy3g9yxz5qv"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan #~'(("./" "share/qlot/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'wrap-and-link-qlot
            (lambda _
              (let* ((share (string-append #$output "/share/qlot"))
                     (qlot (string-append share "/bin/qlot"))
                     (runner (string-append share "/scripts/run.sh"))
                     (cert-dir #$(this-package-input "nss-certs"))
                     (bin (string-append #$output "/bin")))
                (wrap-program runner
                  `("LISP" = ("sbcl"))
                  `("LD_LIBRARY_PATH" prefix
                    (,(string-append #$(this-package-input "openssl") "/lib")))

                  `("SSL_CERT_DIR" = (,(string-append cert-dir "/etc/ssl/certs")))
                  `("SSL_CERT_FILE" = (,(string-append cert-dir "/etc/ssl/certs/ca-certificates.crt")))
                  `("PATH" prefix
                    ,(map (lambda (directory)
                            (string-append directory "/bin"))
                          (list #$(this-package-input "sbcl")))))
                (mkdir-p bin)
                (symlink "../share/qlot/bin/qlot"
                         (string-append bin "/qlot"))))))))
    (inputs (list bash-minimal sbcl openssl nss-certs))
    (home-page "https://qlot.tech/")
    (synopsis "Project-local library installer for Common Lisp")
    (description
     "Qlot is a project-local library installer using Quicklisp.  It installs
libraries into a project-local directory and supports lock files for
reproducible dependency sets.")
    (license license:expat)))

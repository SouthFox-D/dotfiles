(define-module (fox packages window-management)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix git-download)
  #:use-module (guix build-system cargo)

  #:use-module (fox packages rust-crates)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages emacs)
  #:use-module (gnu packages package-management)
  #:use-module (gnu packages build-tools)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages window-management)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages xdisorg)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages llvm)
  #:use-module (gnu packages xorg)
  #:use-module ((guix licenses) #:prefix license:))



(define-public emacs-ewm
  (package
    (name "emacs-ewm")
    (properties '((commit . "594222884ea19577a842003aa4536413a7eaabe6")))
    (version (git-version "0.1.0" "1" (assoc-ref properties 'commit)))
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
              (url "https://codeberg.org/ezemtsov/ewm")
              (commit (assoc-ref properties 'commit))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0hwyn14wk7z1bzcfpqnmkls423gmhg55b0zbjsdrx9zsa2c8rsd6"))))
    (build-system cargo-build-system)
    (arguments
     (list #:install-source? #f
           #:tests? #f                  ;; emit OOM
           #:modules '((guix build cargo-build-system)
                       ((guix build emacs-build-system) #:prefix emacs:)
                       (guix build emacs-utils)
                       (guix build utils))
           #:imported-modules `(,@%cargo-build-system-modules
                                (guix build emacs-utils)
                                (guix build emacs-build-system))
           #:phases
           #~(modify-phases %standard-phases
               (add-after 'unpack 'patch-executables
                 (lambda* (#:key inputs #:allow-other-keys)
                   (substitute* "compositor/src/xwayland/satellite.rs"
                     (("(const XWAYLAND_SATELLITE: &str = ).*" _ prefix)
                      (string-append prefix "\""
                                     (search-input-file inputs "/bin/xwayland-satellite")
                                     "\";")))))

               (add-after 'patch-executables 'fix-cargo-deps
                 (lambda _
                   (chdir "compositor")
                   (delete-file "Cargo.lock")
                   (substitute* "Cargo.toml"
                     (("rev = \"[^\"]+\"") "version = \"*\"")
                     (("git = \"[^\"]+\",?") ""))))
               
               (replace 'install
                 (lambda _
                   (install-file "target/release/libewm_core.so"
                                 (string-append #$output "/lib"))))

               (add-after 'install 'build-lisp
                 (lambda args
                   (with-directory-excursion "../lisp"
                     (substitute* "ewm.el"
                       (("\\(getenv \"EWM_MODULE_PATH\"\\)")
                        (string-append "\"" #$output "/lib/libewm_core.so\"")))

                     (for-each
                      (lambda (phase)
                        (apply (cdr phase) args))
                      (modify-phases emacs:%standard-phases
                        (delete 'unpack)))))))))
    (native-inputs (list
                    emacs               ; some tests fail on emacs-minimal
                    pkg-config))
    (inputs (cons*
             dbus
             glib
             libdisplay-info
             libdrm
             libinput-minimal
             libseat
             libx11
             libxcursor
             libxi
             libxkbcommon
             libxrandr
             mesa
             pipewire
             wayland
             xwayland-satellite
             (lookup-cargo-inputs 'ewm)))
    (home-page "https://codeberg.org/ezemtsov/ewm")
    (synopsis "Emacs Wayland Manager")
    (description "Emacs Wayland Manager - Wayland compositor")
    (license license:gpl3+)))

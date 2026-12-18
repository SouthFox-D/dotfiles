(define-module (fox packages python-zyx)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (gnu packages)
  #:use-module (gnu packages check)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages python)
  #:use-module (gnu packages python-xyz)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-web)
  #:use-module (gnu packages protobuf)
  #:use-module (gnu packages qt)
  #:use-module (gnu packages nss)
  #:use-module (guix build-system copy)
  #:use-module (guix build-system python)
  )

(define-public anki-bin
  (package
   (name "anki-bin")
   (version "26.11")
   (source
    (origin
     (method url-fetch)
     (uri (string-append "https://files.pythonhosted.org/packages/py3/a/aqt/aqt-"
                         version
                         "-py3-none-any.whl"))
     (sha256
      (base32 "1hh4i9zx00g4l2q5csxq6fapahj75bg6y1411wdffwnqv7d1cml0"))))
   (inputs
    `(("anki"
       ,(origin
         (method url-fetch)
         (uri (string-append "https://files.pythonhosted.org/packages/cp310/a/anki/anki-"
                             version
                             "-cp310-abi3-manylinux_2_35_x86_64.whl"))
         (sha256
          (base32 "0ass40l9qjxcrp419xv3p48kwfhr5qks1zq8pwx0pgxmxlk7lssw"))))))
   (build-system copy-build-system)
   (arguments
    (list
     #:phases
     #~(modify-phases
        %standard-phases
        (delete 'validate-runpath)
        (replace 'install
                 (lambda* (#:key source inputs outputs #:allow-other-keys)
                   (let* ((out (assoc-ref outputs "out"))
                          (anki-input (assoc-ref inputs "anki"))
                          (clean-anki-name (string-append "anki-" #$version "-cp310-abi3-manylinux_2_35_x86_64.whl")))
                     (invoke "python3" "-m" "installer"
                             (string-append "aqt-" #$version "-py3-none-any.whl")
                             "--destdir" out
                             "-p" "")
                     (symlink anki-input clean-anki-name)
                     (invoke "python3" "-m" "installer"
                             clean-anki-name
                             "--destdir" out
                             "-p" ""))))
        (add-after 'install 'install-fixes
                   (lambda* (#:key inputs outputs #:allow-other-keys)
                     (let* ((py-ver #$(substring (package-version python) 0 4))
                            (packages-path (string-append #$output "/lib/python" py-ver "/site-packages"))
                            (local-path (string-append #$output packages-path)))
                       (wrap-program (string-append #$output "/bin/anki")
                                     `("PYTHONPATH" prefix (,local-path))))))
        (add-after 'install-fixes 'install-desktop-file
                   (lambda* (#:key outputs #:allow-other-keys)
                     (let* ((out (assoc-ref outputs "out"))
                            (apps (string-append out "/share/applications"))
                            (desktop-file (string-append apps "/anki.desktop")))
                       (mkdir-p apps)
                       (with-output-to-file desktop-file
                         (lambda ()
                           (display
                            (string-join
                             (list "[Desktop Entry]"
                                   "Name=Anki"
                                   "Comment=Spaced repetition program"
                                   (string-append "Exec=" out "/bin/anki")
                                   "Terminal=false"
                                   "Type=Application"
                                   "Icon=anki"
                                   "Categories=Education;Languages;Qt;")
                             "\n")))))))
        )))
   (propagated-inputs
    (list python
          python-hy
          python-pyqt-6
          python-pyqt6-sip
          python-beautifulsoup4
          python-flask
          python-flask-cors
          python-jsonschema
          python-markdown
          python-orjson
          python-protobuf-6
          python-pyqtwebengine-6
          python-send2trash
          python-waitress
          python-decorator
          python-distro
          python-requests
          python-pysocks
          qtsvg
          nss-certs))
   (native-inputs (list python python-installer))
   (supported-systems '("x86_64-linux"))
   (home-page "https://apps.ankiweb.net")
   (synopsis "Spaced repetition program")
   (description
    "Anki's shared backend and web components, and the Qt frontend.")
   (license license:agpl3+)))

(define-public python-edge
  (package
   (inherit python-3.12)
   (name "python-edge")
   (version "3.14.6")
   (source
    (origin
     (method url-fetch)
     (uri (string-append "https://www.python.org/ftp/python/" version
                         "/Python-" version ".tar.xz"))
     (sha256
      (base32 "0qqcyglhbmi0cibkr23j4a2bjzrb9arkkf7344pbvhxfxzfisfql"))
     (patches (search-patches "python-3-deterministic-build-info.patch"))
     (modules '((guix build utils)))
     (snippet '(begin
                   ;; Delete the bundled copy of libexpat.
                   (delete-file-recursively "Modules/expat")
                   (substitute* "Modules/Setup"
                     ;; Link Expat instead of embedding the bundled one.
                     (("^#pyexpat.*")
                      "pyexpat pyexpat.c -lexpat\n"))
                   ;; Delete windows binaries
                   (for-each delete-file
                             (find-files "Lib/distutils/command" "\\.exe$"))))))
    (arguments
     (substitute-keyword-arguments
      (package-arguments python-3.12)
      ((#:configure-flags flags)
       #~(append #$flags 
                 ;; XXX: These flags makes Python significantly faster,
                 ;; but leads to non-reproducible binaries.
                 `("--with-lto" "--enable-optimizations"
                   ,(format #f "PROFILE_TASK=-m test --pgo -j~d --exclude test_generators"
                            (parallel-job-count)))))
      ((#:make-flags flags)
       #~(list (string-join
                (append #$flags
                        '("test_processes"
                          "test_subprocess"
                          "test_os"
                          "test_signal"
                          "test_ctypes"
                          "test_generators"
                          "test_importlib"
                          "test_pathlib"
                          "test_pdb"
                          "test_pkgutil"
                          "test_regrtest"
                          "test_shutil"
                          "test_tarfile"
                          "test_urllib2"
                          "test_urllibnet"
                          "test_zipfile"
                          "test_zipapp"
                          "test_zipimport_support"
                          "test_zipimport")))))
      ((#:phases phases)
       #~(modify-phases #$phases
           (replace 'install-sitecustomize.py
                    #$(customize-site version))))))))

(define-public python-brotab
  (package
   (name "python-brotab")
   (version "bbe40e3fad1dcc7755f4e080c1e40d9b837ccc9d")
   (source (origin
            (method git-fetch)
            (uri (git-reference
                  (url "https://git.southfox.me/southfox/brotab")
                  (commit version)))
            (sha256
             (base32
              "02dls2cj2aghsmlgql55p2lb6ayvw556h8l2qwyq6jdb9ap83v9p"))))
   (arguments
    (list
     #:phases
     #~(modify-phases %standard-phases
                      (add-after 'unpack 'relax-requirements
                                 (lambda _
                                   (substitute* "requirements/base.txt"
                                                (("[<>=]+[^ \n\r]*") ""))))
                      (replace 'check
                               (lambda* (#:key tests? #:allow-other-keys)
                                 (when tests?
                                   (invoke "python" "-m" "pytest" "-vv")))))))
   (build-system python-build-system)
   (propagated-inputs
    (list python-flask python-psutil))
   (native-inputs (list python-pytest python-setuptools python-requests))
   (home-page "https://github.com/balta2ar/brotab")
   (synopsis "Control your browser's tabs from the command line")
   (description "Control your browser's tabs from the terminal.")
   (license license:expat)))

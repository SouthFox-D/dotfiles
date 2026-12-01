(define-module (fox packages binary)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (fox packages licenses)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bootstrap)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages crypto)
  #:use-module (gnu packages elf)
  #:use-module (gnu packages gcc)
  #:use-module (guix build-system copy))

(define-public zellij-bin
  (package
   (name "zellij-bin")
   (version "0.44.3")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/zellij-org/zellij/releases/download/v"
                  version "/zellij-" (cond ((target-aarch64?)
                                            "aarch64")
                                           ((target-x86-64?)
                                            "x86_64")
                                           (else ""))
                  "-unknown-linux-musl.tar.gz"))
            (sha256
             (base32 (cond ((target-aarch64?)
                            "1ys53g41cgwp2zcx7852l7bcz7bk9465jv0k7nbnckb4896m7rhm")
                           ((target-x86-64?)
                            "0lfpr8768jr6z0wsf8n89zrcycw6fqbnaa9819n50zv2i1kk8z0g")
                           (else ""))))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("zellij" "bin/"))))
   (supported-systems (list "aarch64-linux" "x86_64-linux"))
   (home-page "https://github.com/zellij-org/zellij")
   (synopsis "terminal workspace with batteries included")
   (description "Terminal workspace with batteries included.")
   (license license:expat)))

(define-public hugo-bin
  (package
   (name "hugo-bin")
   (version "0.160.0")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/gohugoio/hugo" "/releases/download/v"
                  version "/hugo_extended_" version "_linux-amd64.tar.gz"))
            (sha256
             (base32
              "0zw3dzyygs0yhh9d3xi37xc6k9w0qdqbq3fcjk4dvlkkqwlzh94z"))))
   (build-system copy-build-system)
   (arguments
    (list #:install-plan #~'(("hugo" "bin/"))
          #:phases
          #~(modify-phases %standard-phases
                           (delete 'strip)
                           (add-after 'install 'patch-elf
                                      (lambda _
                                        (let ((hugo (string-append #$output "/bin/hugo")))
                                          (invoke "patchelf" "--set-interpreter"
                                                  (string-append #$(this-package-input "glibc")
                                                                 #$(glibc-dynamic-linker))
                                                  hugo)
                                          (invoke "patchelf" "--set-rpath"
                                                  (string-append (ungexp (this-package-input "gcc")
                                                                         "lib")
                                                                 "/lib")
                                                  hugo)))))))
   (supported-systems '("x86_64-linux"))
   (native-inputs (list patchelf-0.16))
   (inputs (list `(,gcc "lib") glibc))
   (home-page "https://gohugo.io/")
   (synopsis "Static site generator")
   (description
    "Hugo is a static site generator written in Go, optimized for speed and
designed for flexibility.")
   (license license:asl2.0)
   (properties '((upstream-name . "hugo")))))

(define-public frp-bin
  (package
   (name "frp-bin")
   (version "0.65.0")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/fatedier/frp" "/releases/download/v"
                  version "/frp_" version "_linux_amd64.tar.gz"))
            (sha256
             (base32
              "1mg6nwaazvl6gapwjsllc4c0d32nqw84rnh9k65g8wppzp2xikjj"))))
   (build-system copy-build-system)
   (arguments
    (list #:install-plan #~'(("frps" "bin/")
                             ("frpc" "bin/"))))
   (supported-systems '("x86_64-linux"))
   (home-page "https://github.com/fatedier/frp")
   (synopsis "Fast reverse proxy")
   (description
    "A fast reverse proxy to help you expose a local server behind a NAT or firewall to the
internet.")
   (properties '((upstream-name . "frp")))
   (license license:asl2.0)))

(define-public v2rayn-bin
  (package
   (name "v2rayn-bin")
   (version "7.23.4")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/2dust/v2rayN" "/releases/download/"
                  version "/v2rayN-linux-64.zip"))
            (sha256
             (base32
              "17xajnpc2339yysmdnvnablrfghrp5wkab8g51lqmpw42l2c1jyq"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("./" "opt/v2rayn-bin"))
     #:phases
     #~(modify-phases
        %standard-phases
        (add-after 'unpack 'patch-bin
                   (lambda* (#:key outputs #:allow-other-keys)
                     (chmod "v2rayN" #o755))))))
   (supported-systems '("x86_64-linux"))
   (native-inputs (list unzip))
   (home-page "https://github.com/2dust/v2rayN")
   (synopsis "V2ray GUI client")
   (description
    "A GUI client for Windows, Linux and macOS, support Xray and sing-box
and others.")
   (properties '((upstream-name . "v2rayN")))
   (license license:gpl3)))

(define-public nyxt-bin
  (package
   (name "nyxt-bin")
   (version "4.0.0")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/atlas-engineer/nyxt" "/releases/download/"
                  version "/Linux-Nyxt-x86_64.tar.gz"))
            (sha256
             (base32
              "1i296nb9c7h7m3phm1rhz23gfir4wqw7bi48z35hsb1gkcmpmv5z"))))
   (build-system copy-build-system)
   (arguments
    (list #:install-plan
          #~'(("Nyxt-x86_64.AppImage" "opt/nyxt-bin/nyxt"))
          #:phases
          #~(modify-phases %standard-phases
               (delete 'validate-runpath)
               (delete 'make-dynamic-linker-cache)
               (add-after 'install 'install-desktop-file
                 (lambda* (#:key outputs #:allow-other-keys)
                   (let* ((out (assoc-ref outputs "out"))
                          (apps (string-append out "/share/applications"))
                          (desktop-file (string-append apps "/nyxt.desktop")))
                     (mkdir-p apps)
                     (with-output-to-file desktop-file
                       (lambda ()
                         (display
                          (string-join
                           (list "[Desktop Entry]"
                                 "Name=Nyxt"
                                 "Comment=Be Productive"
                                 (string-append "Exec=" out "/opt/nyxt-bin/nyxt %u")
                                 "Terminal=false"
                                 "Type=Application"
                                 "Icon=nyxt"
                                 "Categories=GTK;Network;WebBrowser;"
                                 "MimeType=text/html;text/xml;")
                           "\n"))))))))))
   (supported-systems '("x86_64-linux"))
   (home-page "https://nyxt-browser.com/")
   (synopsis "Extensible web-browser in Common Lisp")
   (description
    "Nyxt is a keyboard-oriented, extensible web-browser designed for power users.
The application has familiar Emacs and VI key-bindings and is fully configurable
and extensible in Common Lisp.")
   (license license:bsd-3)))

(define-public sing-box-bin
  (package
    (name "sing-box-bin")
    (version "1.14.2")
    (source (origin
              (method url-fetch)
              (uri (string-append
                    "https://github.com/SagerNet/sing-box/releases/download/v"
                    version "/sing-box-" version "-linux-"
                    (cond ((target-aarch64?)
                           "arm64")
                          ((target-x86-64?)
                           "amd64")
                          (else "")) ".tar.gz"))
              (sha256
               (base32 (cond ((target-aarch64?)
                              "0zsagsxjm5wbxs8cl24kgjmxwazb4zjiqx3n6mjwccd1pnqiyfml")
                             ((target-x86-64?)
                              "1im0v1yximgb8648d9v0mnm400qx2d6iyhgfh9r47lbpfi6li156")
                             (else ""))))))
    (build-system copy-build-system)
    (arguments (list #:install-plan #~'(("sing-box" "bin/"))))
    (supported-systems (list "aarch64-linux" "x86_64-linux"))
    (home-page "https://sing-box.sagernet.org/")
    (synopsis "Universal proxy platform")
    (description
     "Sing-box is a customizable and univsersal proxy platform that can be used to
create network proxy servers, clients and transparent proxies.")
    (license license:gpl3+)
    (properties '((upstream-name . "sing-box")))))

(define-public opentabletdriver-bin
  (package
   (name "opentabletdriver-bin")
   (version "0.6.8.1")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/OpenTabletDriver/OpenTabletDriver/releases/download/v"
                  version "/opentabletdriver-" version "_linux-x64_binary.tar.gz"))
            (sha256
             (base32
              "1mg1pxxfw2hs2bff2dqhrnaj8b1ij5iz7y062ww9gavi43z2jydi"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("opentabletdriver/usr/local/lib/opentabletdriver/OpenTabletDriver.Daemon" "bin/otd-daemon")
         ("opentabletdriver/usr/local/lib/opentabletdriver/OpenTabletDriver.UX.Gtk" "bin/otd-gui")
         ("opentabletdriver/usr/local/lib/opentabletdriver/OpenTabletDriver.Console" "bin/otd")
         ("opentabletdriver/usr/local/share/libinput/30-vendor-opentabletdriver.quirks"
          "usr/share/libinput/30-vendor-opentabletdriver.quirks")
         ("opentabletdriver/usr/local/lib/modprobe.d/99-opentabletdriver.conf"
          "usr/lib/modprobe.d/99-opentabletdriver.conf")
         ("opentabletdriver/usr/local/lib/modules-load.d/opentabletdriver.conf"
          "usr/lib/modules-load.d/opentabletdriver.conf")
         ("opentabletdriver/etc/udev/rules.d/70-opentabletdriver.rules"
          "usr/lib/udev/rules.d/70-opentabletdriver.rules"))
     #:phases
     #~(modify-phases %standard-phases
                      (delete 'strip)
                      (delete 'validate-runpath)
                      (replace 'unpack
                               (lambda* (#:key source #:allow-other-keys)
                                 (invoke "tar" "-xvf" source))))))
   (supported-systems '("x86_64-linux"))
   (home-page "https://opentabletdriver.net/")
   (synopsis "Open source, cross-platform, user-mode tablet driver")
   (description
    "Open source, cross-platform, user-mode tablet driver")
   (license license:lgpl3)))

(define-public resilio-sync-bin
  (package
   (name "resilio-sync-bin")
   (version "3.1.2")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://files.southfox.gay/public.php/dav/files/ipzWgCdKYpjkTXM/resilio-sync_"
                  (cond ((target-aarch64?)
                         "arm64")
                        ((target-x86-64?)
                         "x64")
                        (else "")) ".tar.gz"))
            (sha256
             (base32 (cond ((target-aarch64?)
                            "0dp19xbiydrdh9sgl3qnb0khrxva44j5kll5csqrz451shw0dhyd")
                           ((target-x86-64?)
                            "1w7hf32iajiw6ab6g2db9d7fml848w8s5375zbjjl7njnd0xvziw")
                           (else ""))))))
   (build-system copy-build-system)
   (arguments (list #:install-plan #~'(("rslsync" "bin/"))
                    #:phases
                    #~(modify-phases %standard-phases
                                     (delete 'strip)
                                     (delete 'validate-runpath)
                                     (add-after 'install 'patch-elf
                                                (lambda _
                                                  (let ((rslsync (string-append #$output "/bin/rslsync")))
                                                    (invoke "patchelf" "--set-rpath"
                                                            (string-append #$(this-package-input "libxcrypt")
                                                                           "/lib"
                                                                           )
                                                            rslsync)
                                                    (invoke "patchelf" "--set-interpreter"
                                                            (string-append #$(this-package-input "glibc")
                                                                           #$(glibc-dynamic-linker))
                                                            rslsync)))))))
   (supported-systems (list "aarch64-linux" "x86_64-linux"))
   (inputs (list glibc libxcrypt))
   (native-inputs (list patchelf-0.16))
   (home-page "https://www.resilio.com/sync/")
   (synopsis "Personal file sync and share powered by P2P")
   (description
    "Save and share life’s most important moments—photos, videos, music, PDFs,
documents, and more—securely across all your devices.")
   (license (nonfree "https://www.resilio.com/legal/copyright/"))))

(define-public yay-bin
  (package
   (name "yay-bin")
   (version "12.5.7")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/Jguer/yay" "/releases/download/v"
                  version "/yay_" version "_x86_64.tar.gz"))
            (sha256
             (base32
              "1cxypnmfczywlrhdcvmz9151x89xg24jcgwgqliv3n9rzp9wbcr8"))))
   (build-system copy-build-system)
   (arguments
    (list #:install-plan #~'(("yay" "bin/"))
          #:phases
          #~(modify-phases %standard-phases
                           (delete 'strip)
                           ;; depends host pacman
                           (delete 'validate-runpath))))
   (supported-systems '("x86_64-linux"))
   (home-page "https://github.com/Jguer/yay")
   (synopsis "Pacman wrapper and AUR helper written in go")
   (description
    "Yet another yogurt. Pacman wrapper and AUR helper written in go.
Pre-compiled.")
   (properties '((upstream-name . "yay")))
   (license license:gpl3+)))

(define-public maddy-bin
  (package
   (name "maddy-bin")
   (version "0.9.5")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/foxcpp/maddy" "/releases/download/v"
                  version "/maddy-" version "-x86_64-linux-musl.tar.zst"))
            (sha256
             (base32
              "1qnmj40bvqh6rr7azb0b9d45w0ni3krr49xv0jwx1jixqkzv6p36"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("maddy" "bin/")
         ("systemd/maddy.service" "etc/systemd/system/"))
     #:phases
     #~(modify-phases
        %standard-phases
        (add-after 'unpack 'patch-exec-path
                   (lambda* (#:key outputs #:allow-other-keys)
                     (let ((out (assoc-ref outputs "out")))
                       (substitute* "systemd/maddy.service"
                                    (("/usr/local/bin/maddy")
                                     (string-append out "/bin/maddy")))))))))
   (supported-systems '("x86_64-linux"))
   (home-page "https://maddy.email")
   (synopsis "Composable all-in-one mail server")
   (description
    "addy Mail Server implements all functionality required to run a e-mail server.
It can send messages via SMTP (works as MTA), accept messages via SMTP (works as MX)
and store messages while providing access to them via IMAP. In addition to that it
implements auxiliary protocols that are mandatory to keep email reasonably secure
(DKIM, SPF, DMARC, DANE, MTA-STS).")
   (properties '((upstream-name . "maddy")))
   (license license:gpl3)))

(define-public restic-bin
  (package
   (name "restic-bin")
   (version "0.20.0")
   (source
    (origin
     (method url-fetch)
     (uri (string-append "https://github.com/restic/restic"
                         "/releases/download/v" version
                         "/restic_" version "_linux_"
                         (cond
                          ((target-x86-64?) "amd64")
                          ((target-aarch64?) "arm64"))
                         ".bz2"))
     (sha256
      (base32 (cond
               ((target-x86-64?) "1xq744vyksc7k2fiwyd1sr2mx2xxz4dy0ldh0d3a4x2hi2krzk8c")
               ((target-aarch64?) "1vrq97a1i9nxgwggrngr6kfd783p7v9jl7d0a9cwpg1rsbgdm20i"))))))
   (build-system copy-build-system)
   (arguments
    `(#:phases
      (modify-phases %standard-phases
                     (replace 'install
                              (lambda* (#:key outputs #:allow-other-keys)
                                (let ((out (assoc-ref outputs "out"))
                                      (bin (string-append "restic_" ,version "_linux_"
                                                          ,(cond
                                                            ((target-x86-64?) "amd64")
                                                            ((target-aarch64?) "arm64")))))
                                  (chmod bin #o755)
                                  (rename-file bin "restic")
                                  (install-file "restic" (string-append out "/bin"))))))))
   (supported-systems '("x86_64-linux" "aarch64-linux"))
   (home-page "https://restic.net")
   (synopsis "Backup program with multiple revisions, encryption and more")
   (description "Restic is a program that does backups right and was designed
with the following principles in mind:

@itemize
@item Easy: Doing backups should be a frictionless process, otherwise you
might be tempted to skip it.  Restic should be easy to configure and use, so
that, in the event of a data loss, you can just restore it.  Likewise,
restoring data should not be complicated.

@item Fast: Backing up your data with restic should only be limited by your
network or hard disk bandwidth so that you can backup your files every day.
Nobody does backups if it takes too much time.  Restoring backups should only
transfer data that is needed for the files that are to be restored, so that
this process is also fast.

@item Verifiable: Much more important than backup is restore, so restic
enables you to easily verify that all data can be restored.  @item Secure:
Restic uses cryptography to guarantee confidentiality and integrity of your
data.  The location the backup data is stored is assumed not to be a trusted
environment (e.g.  a shared space where others like system administrators are
able to access your backups).  Restic is built to secure your data against
such attackers.

@item Efficient: With the growth of data, additional snapshots should only
take the storage of the actual increment.  Even more, duplicate data should be
de-duplicated before it is actually written to the storage back end to save
precious backup space.
@end itemize")
   (license license:bsd-2)
   (properties '((upstream-name . "restic")))))

(define-public atuin-bin
  (package
   (name "atuin-bin")
   (version "v18.16.1")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/atuinsh/atuin/releases/download/"
                  version "/atuin-" (cond ((target-aarch64?)
                                            "aarch64")
                                           ((target-x86-64?)
                                            "x86_64"))
                  "-unknown-linux-musl.tar.gz"))
            (sha256
             (base32 (cond ((target-aarch64?)
                            "0drdkixaciq4khjrx0fghdy2big4fq8afy082qxgw2placaxqiaj")
                           ((target-x86-64?)
                            "02n7m8877bsh0ibjcgmxbyr7k17sfc695m4acl8jyv8jmgx1dvmf"))))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("atuin" "bin/"))))
   (supported-systems (list "aarch64-linux" "x86_64-linux"))
   (home-page "https://atuin.sh/")
   (synopsis "Magical shell history ")
   (description "Atuin replaces your existing shell history with a SQLite
database, and records additional context for your commands. Additionally,
it provides optional and fully encrypted synchronisation of your history
between machines, via an Atuin server.")
   (license license:expat)
   (properties '((upstream-name . "atuin")))))

(define-public act-bin
  (package
   (name "act-bin")
   (version "v0.2.84")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/nektos/act/releases/download/"
                  version "/act_Linux_" (cond ((target-aarch64?)
                                            "arm64")
                                           ((target-x86-64?)
                                            "x86_64"))
                  ".tar.gz"))
            (sha256
             (base32 (cond ((target-aarch64?)
                            "0p3scxl9znmpcrhzwl1qix6x9yaikyycjmn960bv0bw6qhkpyv0i")
                           ((target-x86-64?)
                            "1qhngr97wd35mi4r5hz43wrml9p1gsj3yb95sc5za3yqn1gm5m0r"))))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("act" "bin/"))))
   (supported-systems (list "aarch64-linux" "x86_64-linux"))
   (home-page "https://nektosact.com/")
   (synopsis "Run your GitHub Actions locally")
   (description "Think globally, act locally.")
   (license license:expat)
   (properties '((upstream-name . "act")))))

(define-public uv-bin
  (package
   (name "uv-bin")
   (version "0.12.0")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/astral-sh/uv/releases/download/"
                  version "/uv-" (cond ((target-aarch64?)
                                        "aarch64")
                                       ((target-x86-64?)
                                        "x86_64"))
                  "-unknown-linux-musl.tar.gz"))
            (sha256
             (base32 (cond ((target-aarch64?)
                            "05babpvjc6g7hk8bpciby76wk98980zwlgffdg3b38l807rbnvwk")
                           ((target-x86-64?)
                            "1136a9cg01nqcdlrn3bj02acg42pmyzrwid7q4dq0kgwrzcajh1k"))))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("uv" "bin/") ("uvx" "bin/"))))
   (supported-systems (list "aarch64-linux" "x86_64-linux"))
   (home-page "https://docs.astral.sh/uv/")
   (synopsis "Python package and project manager written in Rust")
   (description
    "@command{uv} is a high-performance Python package and project manager
written in Rust, known for its execution speed and compatibility with existing
tools.")
   (license (list license:asl2.0 license:expat))
   (properties '((upstream-name . "uv")))))

(define-public babashka-bin
  (package
   (name "babashka-bin")
   (version "1.12.217")
   (source (origin
            (method url-fetch)
            (uri (string-append "https://github.com/babashka/babashka/releases/download/v"
                                version "/babashka-" version "-linux-amd64-static.tar.gz" ))
            (sha256
             (base32 "11n45qpxnbjx3yp0d1wr7vxd6g3cvpmgyvg5mf0sy82hapjgyyqk"))))
   (build-system copy-build-system)
   (supported-systems '("x86_64-linux"))
   (arguments
    `(#:install-plan '(("bb" "bin/"))))
   (synopsis "Native, fast starting Clojure interpreter for scripting")
   (description "Babashka is a native Clojure interpreter for scripting with fast startup.
Its main goal is to leverage Clojure in places where you would be using bash otherwise.")
   (home-page "https://babashka.org/")
   (license license:epl1.0)))

(define-public kanata-bin
  (package
   (name "kanata-bin")
   (version "1.12.0")
   (source (origin
            (method url-fetch)
            (uri (string-append "https://github.com/jtroo/kanata/releases/download/v"
                                version "/linux-binaries-x64.zip" ))
            (sha256
             (base32 "0djgfp4z448xpjckj02h2yvkzy746zfal6q6g53cbmy5cwaxkv8b"))))
   (build-system copy-build-system)
   (supported-systems '("x86_64-linux"))
   (arguments
    (list #:install-plan
          #~'(("kanata_linux_x64" "bin/kanata"))
          #:phases
          #~(modify-phases %standard-phases
                           (delete 'validate-runpath))))
   (native-inputs (list unzip))
   (synopsis "Multi-layer keyboard customization")
   (description
    "Kanata is a keyboard re-mapper.  It supports multiple layers of key,
  and advanced key behavior customization, such as tap-hold, macros and
  Unicode.")
   (home-page "https://github.com/jtroo/kanata")
   (properties '((upstream-name . "kanata")))
   (license license:lgpl3)))

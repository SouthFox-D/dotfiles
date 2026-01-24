(define-module (fox packages wow-addons)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (fox packages licenses)
  #:use-module (guix packages)
  #:use-module (gnu packages compression)
  #:use-module (guix download)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix build-system copy))

(define-public consoleport
  (package
   (name "ConsolePort")
   (version "3.1.18")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/seblindfors/ConsolePort/releases/download/"
                  version "/ConsolePort-" version ".zip"))
            (sha256
             (base32
              "133qcf147cx90ggyj1jlbp7iv10xrggysqib6bwbya5wla3p5xxa"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:phases
     #~(modify-phases
        %standard-phases
        (replace 'unpack
                 (lambda* (#:key source #:allow-other-keys)
                   (invoke "unzip" source))))))
   (native-inputs (list unzip))
   (synopsis "Game Controller Addon for World of Warcraft")
   (description "ConsolePort is an interface add-on for World of Warcraft
that will give you a handful of nifty features in order to let you play
the game on a controller - without inconvenience.")
   (home-page "https://github.com/seblindfors/ConsolePort")
   (license license:gpl2)))

(define-public immersion
  (package
   (name "Immersion")
   (version "1.4.49")
   (source (origin
            (method git-fetch)
            (uri (git-reference
                  (url "https://github.com/seblindfors/Immersion.git")
                  (commit version)))
            (sha256
             (base32
              "14hdvdi98rv1nwnrxlvvlz61hyv7k1pm09bcjav5sxzp5jcf4c0n"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:install-plan
     #~'(("." "Immersion"))))
   (synopsis "Immersive questing addon for World of Warcraft.")
   (description "Immersive questing addon for World of Warcraft.")
   (home-page "https://github.com/seblindfors/Immersion")
   (license license:artistic2.0)))

(define-public weakauras
  (package
   (name "WeakAuras")
   (version "5.20.7")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/WeakAuras/WeakAuras2/releases/download/"
                  version "/WeakAuras-" version ".zip"))
            (sha256
             (base32
              "0sv1sw6wfimpl8q6g5f501aa8vqq3rd32x1dnz0pclb0gxyr53k5"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:phases
     #~(modify-phases
        %standard-phases
        (replace 'unpack
                 (lambda* (#:key source #:allow-other-keys)
                   (invoke "unzip" source))))))
   (native-inputs (list unzip))
   (synopsis " Provides a powerful framework to display customizable
graphics on your screen.")
   (description "World of Warcraft addon that provides a powerful
framework to display customizable graphics on your screen.")
   (home-page "https://weakauras.wtf")
   (license license:gpl2)))

(define-public cell
  (package
   (name "Cell")
   (version "r274-release")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/enderneko/Cell/releases/download/"
                  version "/Cell-" version ".zip"))
            (sha256
             (base32
              "0faszf94pxh76iwnpsprpr1bmzaiss01cpsk2z7a9v429pabg8sm"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:phases
     #~(modify-phases
        %standard-phases
        (replace 'unpack
                 (lambda* (#:key source #:allow-other-keys)
                   (invoke "unzip" source))))))
   (native-inputs (list unzip))
   (synopsis "A World of Warcraft raid frame addon")
   (description "Cell is a nice raid frame addon inspired by several great
addons, such as CompactRaid, Grid2, Aptechka and VuhDo. With a more
human-friendly interface, Cell can provide a better user experience, better
than ever.")
   (home-page "https://github.com/enderneko/Cell")
   (license (custom "https://github.com/enderneko/Cell/blob/master/LICENSE.txt"))))

(define-public deadly-boss-mods
  (package
   (name "DeadlyBossMods")
   (version "12.0.13")
   (source (origin
            (method url-fetch)
            (uri (string-append
                  "https://github.com/DeadlyBossMods/DeadlyBossMods/releases/download/"
                  version "/DBM-Core-" version ".zip"))
            (sha256
             (base32
              "1wfq36frpfcwnkz72s7mr4s0wkv77l9ihzak94b834isdqjdcs9l"))))
   (build-system copy-build-system)
   (arguments
    (list
     #:phases
     #~(modify-phases
        %standard-phases
        (replace 'unpack
                 (lambda* (#:key source #:allow-other-keys)
                   (invoke "unzip" source))))))
   (native-inputs (list unzip))
   (synopsis "The ultimate encounter helper to give you fight info that's easy
to process at a glance.")
   (description "DBM aims to focus on what's happening to you, and what YOU
need to do about it.")
   (home-page "https://www.curseforge.com/wow/addons/deadly-boss-mods")
   (license (custom "https://github.com/DeadlyBossMods/DeadlyBossMods/blob/master/LICENSE"))))

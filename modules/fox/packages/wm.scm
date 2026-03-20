(define-module (fox packages wm)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (gnu packages wm))

(define-public eww-edge
  (package
   (inherit eww)
   (name "eww-edge")
   (version "edge")
      (source
       (origin
         (method git-fetch)
         (uri (git-reference
               (url "https://github.com/elkowar/eww")
               (commit "865cf631d5bbb5f9fccc99b3f4cc80b9eeada18c")))
         (sha256
          (base32 "185kgp0psi3an4x46kh45klgm388vk743wsn9agzfzrcadf7dgbw"))))))

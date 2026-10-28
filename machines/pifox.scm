(define-module (machines pifox)
  #:use-module (machines base)
  #:use-module (fox machine)
  #:use-module (fox services)
  #:use-module (fox template)
  #:use-module (arch services)
  #:use-module (arch shepherd)
  #:use-module (arch overlay)
  #:use-module (arch accounts)
  #:use-module (arch web)
  #:use-module (gnu services)
  #:use-module (gnu services web)
  #:use-module (gnu home services)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages)
  #:use-module (gnu packages syncthing)
  #:use-module (gnu packages dns)
  #:use-module (guix gexp)
  #:use-module (fox packages misc)
  #:use-module (fox packages binary)
  #:use-module (fox packages networking)
  #:use-module (fox packages web)
  #:use-module (ice-9 format)
  #:export (pifox))

(define (profile-podman-up)
  '(list "guix"
    "shell" "-p" "/root/.guix-arch/profile"
    "--"
    "podman" "compose" "up" "--force-recreate"))

(define-machine pifox
  (extends base-home server-backup)
  (home
    (packages '("webhook" "podman" "podman-compose"))
    (podman-apps '(anki-sync calibre-web miniflux readeck searxng vaultwarden))
    (services (list (simple-service 'pi-home-shepherd home-shepherd-service-type
                                    (list
                                     (shepherd-service
                                      (documentation "Start syncthing")
                                      (provision '(syncthing))
                                      (start #~(make-forkexec-constructor
                                                (list #$(file-append syncthing "/bin/syncthing")
                                                      "serve" "--no-browser" "--no-restart")))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t))
                                     (shepherd-service
                                      (documentation "Start webhook")
                                      (provision '(webhook))
                                      (start #~(make-forkexec-constructor
                                                (list (string-append (getenv "HOME") "/.guix-home/profile/bin/webhook")
                                                      "-hooks" #$(fox-file "files/infra/pi-webhooks.yml")
                                                      "-template"
                                                      "-port" "8082"
                                                      "-ip" "127.0.0.1")))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t))
                                     (shepherd-service
                                      (documentation "Start fairy-ring")
                                      (provision '(fairy-ring))
                                      (start #~(make-forkexec-constructor
                                                (list (string-append (getenv "HOME") "/.config/guix/current/bin/guix")
                                                      "shell" "--network" "-C"
                                                      "-m" "manifest.scm"
                                                      "--"
                                                      "guile" "-L" "." "app.scm")
                                                #:directory (string-append (getenv "HOME") "/fairy-ring")))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t)))))))
  (foreign
    (packages '())
    (templates `(("/etc/smartdns/smartdns.conf" . ,(fox-file "files/smartdns/smartdns.conf"))))
    (services (list (simple-service 'pi-extre-packages arch-profile-service-type
                                    (specifications->packages (list "python" "python-hy" "python-requests"
                                                                    "podman" "podman-compose")))
                    (service arch-account-deploy-service-type
                             (list (arch-account-configuration
                                    (name (getenv "SUDO_USER"))
                                    (shell "zsh"))))
                    (service arch-files-service-type
                             (list `("etc/smartdns/china-list" ,dnsmasq-china-list-smartdns)))
                    (service foreign-nginx-service-type
                             (nginx-configuration
                              (inherit (nginx-configuration))
                              (nginx nginx-fox)))
                    (simple-service 'pi-nginx foreign-nginx-service-type
                                    (list
                                     (default-proxy-service '("hole.pi.foxnet.internal" "hole.pi.foxnet.znet") "8081")
                                     (default-proxy-service '("library.pi.foxnet.internal" "library.pi.foxnet.znet") "8083")
                                     (default-proxy-service '("rslsync.pi.foxnet.internal" "rslsync.pi.foxnet.znet") "8089")
                                     (nginx-server-configuration
                                      (listen '("80"))
                                      (server-name '("blog.southfox.me"))
                                      (root "")
                                      (locations
                                       (list
                                        (nginx-location-configuration
                                         (uri (string-append "/"))
                                         (body '("set_real_ip_from 0.0.0.0/0;"
                                                 "real_ip_header X-Forwarded-For;"
                                                 "root /var/www/blog;"))))))
                                     (nginx-server-configuration
                                      (listen '("80"))
                                      (server-name '("anki.southfox.gay"))
                                      (root "")
                                      (index '())
                                      (locations
                                       (list
                                        (nginx-location-configuration
                                         (uri "/")
                                         (body `("proxy_pass http://127.0.0.1:10880;"
                                                 "proxy_set_header Host $host;"
                                                 "set_real_ip_from 0.0.0.0/0;"
                                                 "proxy_set_header X-Real-IP $remote_addr;"
                                                 "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                                 "proxy_redirect off;"
                                                 "proxy_http_version 1.1;"
                                                 "proxy_set_header   Upgrade         $http_upgrade;"
                                                 "proxy_set_header   Connection      \"upgrade\";"
                                                 "client_max_body_size 10M;"))))))
                                     (let ((pi-webhook-path (get-env "PI_WEBHOOK_PATH")))
                                       (nginx-server-configuration
                                        (listen '("80"))
                                        (server-name '("pi-webhook.southfox.me"))
                                        (root "")
                                        (index '())
                                        (locations
                                         (list
                                          (nginx-location-configuration
                                           (uri (string-append "~ ^/" pi-webhook-path "/(.*)$"))
                                           (body `(,(string-append "rewrite ^/" pi-webhook-path "/(.*)$ /hooks/$1 break;")
                                                   "proxy_pass http://127.0.0.1:8082;"
                                                   "proxy_set_header Host $host;"
                                                   "proxy_set_header X-Real-IP $remote_addr;"
                                                   "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                                   "proxy_set_header X-Forwarded-Proto $scheme;")))))))
                                     (nginx-server-configuration
                                      (listen '("80"))
                                      (server-name '("woods.southfox.me"))
                                      (root "")
                                      (index '())
                                      (locations
                                       (list
                                        (nginx-location-configuration
                                         (uri "/")
                                         (body `("proxy_pass http://127.0.0.1:8080;"
                                                 "proxy_set_header Host $host;"
                                                 "set_real_ip_from 0.0.0.0/0;"
                                                 "proxy_set_header X-Real-IP $remote_addr;"
                                                 "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                                 "proxy_redirect off;"
                                                 "proxy_http_version 1.1;"
                                                 "proxy_set_header   Upgrade         $http_upgrade;"
                                                 "proxy_set_header   Connection      \"upgrade\";"
                                                 "client_max_body_size 10M;"))))))
                                     (nginx-server-configuration
                                      (listen '("80"))
                                      (server-name '("rss.southfox.gay"))
                                      (root "")
                                      (index '())
                                      (locations
                                       (list
                                        (nginx-location-configuration
                                         (uri "/")
                                         (body `("proxy_pass http://127.0.0.1:8084;"
                                                 "set_real_ip_from 0.0.0.0/0;"
                                                 "real_ip_header X-Forwarded-For;"
                                                 "proxy_set_header Host $host;"
                                                 "proxy_set_header X-Real-IP $remote_addr;"
                                                 "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                                 "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                                     (nginx-server-configuration
                                      (listen '("80"))
                                      (server-name '("readit.southfox.gay"))
                                      (root "")
                                      (index '())
                                      (locations
                                       (list
                                        (nginx-location-configuration
                                         (uri "/")
                                         (body `("proxy_pass http://127.0.0.1:8085;"
                                                 "set_real_ip_from 0.0.0.0/0;"
                                                 "real_ip_header X-Forwarded-For;"
                                                 "client_max_body_size 50M;"
                                                 "proxy_set_header Host $host;"
                                                 "proxy_set_header X-Real-IP $remote_addr;"
                                                 "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                                 "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                                     (nginx-server-configuration
                                      (listen '("80"))
                                      (server-name '("search.southfox.gay"))
                                      (root "")
                                      (index '())
                                      (locations
                                       (list
                                        (nginx-location-configuration
                                         (uri "/")
                                         (body `("proxy_pass http://127.0.0.1:8086;"
                                                 "set_real_ip_from 0.0.0.0/0;"
                                                 "real_ip_header X-Forwarded-For;"
                                                 "proxy_set_header Host $host;"
                                                 "access_log off;"
                                                 "proxy_set_header X-Real-IP $remote_addr;"
                                                 "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                                 "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                                     (nginx-server-configuration
                                      (listen '("80"))
                                      (server-name '("vault.southfox.gay"))
                                      (root "")
                                      (index '())
                                      (locations
                                       (list
                                        (nginx-location-configuration
                                         (uri "/")
                                         (body `("proxy_pass http://127.0.0.1:8087;"
                                                 "set_real_ip_from 0.0.0.0/0;"
                                                 "real_ip_header X-Forwarded-For;"
                                                 "proxy_set_header Host $host;"
                                                 "proxy_http_version 1.1;"
                                                 "proxy_set_header   Upgrade         $http_upgrade;"
                                                 "proxy_set_header   Connection      \"upgrade\";"
                                                 "proxy_set_header X-Real-IP $remote_addr;"
                                                 "proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;"
                                                 "proxy_set_header X-Forwarded-Proto $scheme;"))))))
                                     ))
                    (simple-service 'pi-shepherd arch-shepherd-service-type
                                    (list
                                     (shepherd-service
                                      (documentation "Start zerotier")
                                      (provision '(zerotier))
                                      (start #~(make-forkexec-constructor
                                                (list #$(file-append zerotier "/sbin/zerotier-one"))))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t))
                                     (shepherd-service
                                      (documentation "Start sing-box daemon")
                                      (provision '(sing-box))
                                      (respawn-limit ''(20 . 180))
                                      (respawn-delay 10)
                                      (start #~(make-forkexec-constructor
                                                (list #$(file-append sing-box-bin "/bin/sing-box")
                                                      "run" "-C" "/etc/sing-box/conf")))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t))
                                     (shepherd-service
                                      (documentation "Start pihole")
                                      (provision '(pihole))
                                      (start #~(make-forkexec-constructor
                                                #$(profile-podman-up)
                                                #:directory
                                                (string-append #$(getenv "SUDO_HOME") "/pihole")))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t))
                                     (shepherd-service
                                      (documentation "Start cloudflared")
                                      (provision '(cloudflared))
                                      (respawn-limit ''(5 . 60))
                                      (respawn-delay 10)
                                      (start #~(make-forkexec-constructor
                                                (list #$(file-append cloudflared-bin "/bin/cloudflared")
                                                      "tunnel" "run"
                                                      "--protocol" "http2"
                                                      "--token" #$(get-env "CLOUDFLARED_TUNNEL_TOKEN"))))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t))
                                     (shepherd-service
                                      (documentation "Start smartdns")
                                      (provision '(smartdns))
                                      (start #~(make-forkexec-constructor
                                                (list #$(file-append smartdns "/sbin/smartdns") "-f")))
                                      (stop #~(make-kill-destructor))
                                      (auto-start? #t))))))))

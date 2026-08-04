(define current-machine-name
  (cond
   ((string=? (gethostname) "den")      'den)
   ((string=? (gethostname) "hole")     'hole)
   ((string=? (gethostname) "hive")     'hive)
   ((string=? (gethostname) "pifox")    'pifox)
   ((string=? (gethostname) "basefox")  'basefox)
   ((string=? (gethostname) "mastfox")  'mastfox)
   ((string=? (gethostname) "alifox")   'alifox)
   ((string=? (gethostname) "trailfox") 'trailfox)
   ((string=? (gethostname) "txfox")    'txfox)
   ((or (equal? "deck" (getenv "SUDO_USER"))
        (equal? "deck" (getlogin)))     'deck)
   ((equal? "lighthouse" (getlogin))    'lighthouse)
   (else (error "unknown machine" (gethostname)))))

(define den-machine?  (eq? current-machine-name 'den))
(define hole-machine? (eq? current-machine-name 'hole))
(define work-machine? (eq? current-machine-name 'hive))
(define pi-machine?   (eq? current-machine-name 'pifox))
(define deck-machine? (eq? current-machine-name 'deck))
(define touchable-machine?
  (not (member current-machine-name
               '(basefox mastfox alifox txfox trailfox lighthouse))))
(define pc-group?
  (and touchable-machine?
       (not deck-machine?)
       (not pi-machine?)))

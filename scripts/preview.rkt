#lang racket/base
;; Serves the built book (dist/) on the local machine for preview.
(require racket/cmdline web-server/servlet-env web-server/http)

(define port 8765)
(define directory (build-path "dist"))
(command-line
 #:args ()
 #:once-each
 [("-p" "--port") value "Listen port" (set! port (string->number value))]
 [("-d" "--directory") value "Directory to serve" (set! directory value)])
(unless (directory-exists? directory)
  (raise-user-error 'preview "No directory at ~a; build the book first" directory))
(serve/servlet (lambda (request)
                 (response/full 404 #"Not Found" (current-seconds) TEXT-MIME-TYPE '() (list #"Not found")))
  #:command-line? #t
  #:listen-ip "127.0.0.1" #:port port
  #:extra-files-paths (list directory))

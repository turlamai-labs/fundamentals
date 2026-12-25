#lang racket/base
;; Execute deterministic, local Racket examples without accessing production
;; data. Blocks that need a person (a server that runs until Ctrl+C) carry
;; the marker `;; run manually` and are skipped.
(require racket/file racket/path racket/string racket/system)

(define root (simplify-path (build-path (path-only (find-system-path 'run-file)) 'up)))
(define timeout-seconds 20)
(define marker ";; run manually")

(define (chapters)
  (sort (filter (lambda (p) (regexp-match? #px"[.]md$" (path->string p)))
                (directory-list (build-path root "chapters") #:build? #true))
        string<? #:key path->string))

(define (racket-blocks chapter)
  (regexp-match* #px"(?m:^```racket[ \t]*\r?\n(?s:(.*?))^```[ \t]*\r?$)"
                 (regexp-replace* #rx"\r\n" (file->string chapter) "\n")
                 #:match-select cadr))

;; Runs a file with Racket in `directory` and returns its status, output and
;; error text; a program that runs past the timeout is killed and yields #f.
(define (run file directory)
  (define out-file (build-path directory "example.stdout"))
  (define err-file (build-path directory "example.stderr"))
  (define custodian (make-custodian))
  (define out (open-output-file out-file #:exists 'truncate/replace))
  (define err (open-output-file err-file #:exists 'truncate/replace))
  (define process
    (let-values ([(process _in _out _err) 
                   (parameterize ([current-custodian custodian] [current-directory directory])
                     (subprocess out #f err (find-executable-path "racket") file))])
      process))
  (define done (make-channel))
  (thread (lambda () (subprocess-wait process) (channel-put done #t)))
  (define finished (sync/timeout timeout-seconds done))
  (define result
    (and finished
         (begin (close-output-port out)
                (close-output-port err)
                (list (subprocess-status process) (file->bytes out-file) (file->bytes err-file)))))
  (custodian-shutdown-all custodian)
  result)

(define temp (make-temporary-file "fundamentals-examples-~a" 'directory))
(define-values (count manual)
  (dynamic-wind
    void
    (lambda ()
      (for*/fold ([count 0] [manual 0])
                ([chapter (in-list (chapters))]
                 [code (in-list (racket-blocks chapter))])
        (cond
          [(string-contains? code marker) (values count (add1 manual))]
          [else
           (define file (build-path temp "example.rkt"))
           (display-to-file code file #:exists 'truncate/replace)
           (define result (run file temp))
           (unless result (error 'verify-examples "~a: example timed out" (file-name-from-path chapter)))
           (define status (list-ref result 0))
           (define out (bytes->string/utf-8 (list-ref result 1)))
           (define err (bytes->string/utf-8 (list-ref result 2)))
           (unless (zero? status)
             (error 'verify-examples "~a: ~a" (file-name-from-path chapter) err))
           (printf "~a ~a\n" (file-name-from-path chapter) (string-trim out))
           (values (add1 count) manual)])))
    (lambda () (delete-directory/files temp))))

(unless (>= count 4) (error 'verify-examples "Expected at least four runnable Racket examples"))
(printf "Verified ~a Racket code examples (~a run manually)\n" count manual)

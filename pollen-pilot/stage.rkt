#lang racket/base
(require racket/file racket/path racket/list racket/string folio/publication)
(define pilot (publication-root))
(define chapters "chapters")
(define output (build-path pilot "ch"))
(make-directory* output)
(define files
  (sort (filter (lambda (p) (regexp-match? #rx"[.]md$" (path->string p)))
                (directory-list chapters))
        string<? #:key path->string))
(define entries
  (for/list ([p (in-list files)])
    (define name (path->string p))
    (define slug (substring name 0 (- (string-length name) 3)))
    (define url (string-append "ch/" slug ".html"))
    (define source (build-path chapters p))
    (markdown-chapter source slug url (build-path pilot (string-append url ".pmd")))))
;; Preserve the historical deep links from the previous publication.
(define aliases
  '(("06-os.html" . "07-os.html")
    ("07-data-shapes.html" . "08-data-shapes.html")
    ("08-network.html" . "09-network.html")
    ("09-cloud.html" . "10-cloud.html")
    ("10-ai-landscape.html" . "11-ai-landscape.html")
    ("11-ai-collab.html" . "12-ai-collab.html")
    ("12-deploy.html" . "13-deploy.html")
    ("13-debug.html" . "14-debug.html")
    ("14-secrets.html" . "15-secrets.html")
    ("15-cost.html" . "16-cost.html")
    ("16-data.html" . "17-data.html")
    ("17-versions.html" . "18-versions.html")
    ("18-security.html" . "19-security.html")
    ("19-crypto.html" . "20-crypto.html")
    ("20-privacy.html" . "21-privacy.html")
    ("21-ask-for-help.html" . "22-ask-for-help.html")
    ("22-maintenance.html" . "23-maintenance.html")
    ("23-50-questions.html" . "24-50-questions.html")))
(for ([alias (in-list aliases)])
  (define destination (cdr alias))
  (unless (file-exists? (build-path output (string-append destination ".pmd")))
    (error 'stage "Invalid legacy redirect: ~a" alias))
  (display-to-file
   (format "<!doctype html><html lang=\"zh-CN\"><head><meta charset=\"utf-8\"><meta http-equiv=\"refresh\" content=\"0;url=~a\"><link rel=\"canonical\" href=\"~a\"><title>章节已迁移</title></head><body><p>章节已迁移。<a href=\"~a\">继续阅读</a></p></body></html>" destination destination destination)
   (build-path output (car alias)) #:exists 'truncate/replace))

(write-chapter-index
 (hasheq 'title "AI 时代的基本功" 'id "fundamentals"
         'repository "turlamai-labs/fundamentals" 'branch "main"
         'legacy (hasheq 'resume "atb:last" 'size "atb:fs"
                         'aliases (for/hasheq ([alias (in-list aliases)])
                                    (values (string->symbol (string-append "ch/" (car alias)))
                                            (string-append "ch/" (cdr alias))))))
 entries)

(display-to-file (string-replace (chapter-template "AI 时代的基本功 · 吉人" "../" "") " data-slug=\"\"" "")
                 (build-path output "template.html"))
(define homepage-template (build-path pilot "template.html"))
(define original-template (file->string homepage-template))
(check (string-contains? original-template "<!-- STATIC_TOC -->") "Missing static TOC marker")
(display-to-file (string-replace original-template "<!-- STATIC_TOC -->" (grouped-directory entries (call-with-input-file "pollen-pilot/directory.rktd" read)))
                 homepage-template #:exists 'truncate/replace)

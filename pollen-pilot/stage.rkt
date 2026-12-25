#lang racket/base
(require racket/path folio/publication)

;; Folio stages the chapters, writes the reader template of the chapter
;; directory, fills the homepage directory from the manifest and publishes
;; the historical chapter addresses named by the manifest as redirects; the
;; reader receives them as aliases for reading state saved under them.
(define entries
  (markdown-chapters "chapters"
                     #:url (lambda (source slug) (string-append "ch/" slug ".html"))))

(write-chapter-index
 (hasheq 'title "AI 时代的基本功" 'id "fundamentals"
         'repository "turlamai-labs/fundamentals" 'branch "main"
         'legacy (hasheq 'resume "atb:last" 'size "atb:fs"))
 entries)

(write-chapter-templates! entries "AI 时代的基本功 · 吉人")

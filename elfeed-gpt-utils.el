;;; elfeed-gpt-utils.el --- Utility functions for elfeed-gpt -*- lexical-binding: t; -*-

;; Copyright (C) 2025

;; This is free and unencumbered software released into the public domain.

;;; Commentary:

;; Shared utility functions for the elfeed-gpt package.
;; Provides helpers for content extraction, formatting, and processing.

;;; Code:

(require 'elfeed)
(require 'elfeed-db)

;;; Content extraction utilities

(defun elfeed-gpt-utils-word-count (text)
  "Count words in TEXT."
  (length (split-string (string-trim text) "[ \t\n]+" t)))

(defun elfeed-gpt-utils-estimate-tokens (text)
  "Estimate the number of tokens in TEXT.
Uses a rough approximation: words * 1.3 for GPT models."
  (ceiling (* (elfeed-gpt-utils-word-count text) 1.3)))

(defun elfeed-gpt-utils-truncate-to-tokens (text max-tokens)
  "Truncate TEXT to approximately MAX-TOKENS tokens.
Returns truncated text with ellipsis if truncation occurred."
  (let* ((estimated-tokens (elfeed-gpt-utils-estimate-tokens text))
         (target-length (if (> estimated-tokens max-tokens)
                           (floor (* (length text) (/ (float max-tokens)
                                                       estimated-tokens)))
                         (length text))))
    (if (>= target-length (length text))
        text
      (concat (substring text 0 target-length) "\n\n[Content truncated to fit token limit...]"))))

;;; Article metadata extraction

(defun elfeed-gpt-utils-get-article-metadata (entry)
  "Extract metadata from ENTRY as a plist.
Returns a plist with keys: :title :link :feed-title :date :tags :authors."
  (let* ((feed (elfeed-entry-feed entry))
         (authors (elfeed-meta entry :authors))
         (categories (elfeed-meta entry :categories)))
    (list :title (elfeed-entry-title entry)
          :link (elfeed-entry-link entry)
          :feed-title (and feed (elfeed-feed-title feed))
          :feed-url (and feed (elfeed-feed-url feed))
          :date (elfeed-entry-date entry)
          :tags (elfeed-entry-tags entry)
          :authors authors
          :categories categories)))

(defun elfeed-gpt-utils-format-metadata (metadata)
  "Format METADATA plist into a human-readable string."
  (let ((title (plist-get metadata :title))
        (link (plist-get metadata :link))
        (feed-title (plist-get metadata :feed-title))
        (date (plist-get metadata :date))
        (authors (plist-get metadata :authors))
        (categories (plist-get metadata :categories))
        (tags (plist-get metadata :tags)))
    (concat
     (format "Title: %s\n" (or title "Unknown"))
     (when link (format "Link: %s\n" link))
     (when feed-title (format "Feed: %s\n" feed-title))
     (when date
       (format "Date: %s\n" (format-time-string "%Y-%m-%d %H:%M"
                                                (seconds-to-time date))))
     (when authors
       (format "Authors: %s\n"
               (mapconcat (lambda (author)
                           (or (plist-get author :name)
                               (plist-get author :email)
                               "Unknown"))
                         authors ", ")))
     (when categories
       (format "Categories: %s\n" (mapconcat #'identity categories ", ")))
     (when tags
       (format "Tags: %s\n" (mapconcat #'symbol-name tags ", "))))))

;;; Text processing utilities

(defun elfeed-gpt-utils-clean-whitespace (text)
  "Clean excessive whitespace from TEXT."
  (let ((cleaned text))
    ;; Normalize line endings
    (setq cleaned (replace-regexp-in-string "\r\n" "\n" cleaned))
    ;; Remove trailing whitespace from each line
    (setq cleaned (replace-regexp-in-string "[ \t]+$" "" cleaned))
    ;; Collapse multiple spaces
    (setq cleaned (replace-regexp-in-string "[ \t]+" " " cleaned))
    ;; Collapse multiple newlines (keep max 2)
    (setq cleaned (replace-regexp-in-string "\n\n\n+" "\n\n" cleaned))
    (string-trim cleaned)))

(defun elfeed-gpt-utils-extract-links (text)
  "Extract all URLs from TEXT.
Returns a list of URLs found in the text."
  (let ((urls '())
        (url-regex "https?://[^ \t\n\r\"<>]+"))
    (with-temp-buffer
      (insert text)
      (goto-char (point-min))
      (while (re-search-forward url-regex nil t)
        (push (match-string 0) urls)))
    (nreverse (delete-dups urls))))

;;; Entry filtering and selection

(defun elfeed-gpt-utils-filter-entries (predicate)
  "Filter elfeed entries using PREDICATE function.
PREDICATE should take one argument (an entry) and return non-nil for matches.
Returns a list of matching entries."
  (let ((matches '()))
    (with-elfeed-db-visit (entry _feed)
      (when (funcall predicate entry)
        (push entry matches)))
    (nreverse matches)))

(defun elfeed-gpt-utils-get-recent-entries (n &optional filter)
  "Get the N most recent entries, optionally matching FILTER.
FILTER should be a function taking an entry and returning non-nil for matches."
  (let ((entries '())
        (count 0))
    (with-elfeed-db-visit (entry _feed)
      (when (or (not filter) (funcall filter entry))
        (push entry entries)
        (cl-incf count)
        (when (>= count n)
          (elfeed-db-return))))
    (nreverse entries)))

;;; Export utilities

(defun elfeed-gpt-utils-export-entry-as-markdown (entry)
  "Export ENTRY as a markdown-formatted string."
  (let* ((metadata (elfeed-gpt-utils-get-article-metadata entry))
         (title (plist-get metadata :title))
         (link (plist-get metadata :link))
         (feed-title (plist-get metadata :feed-title))
         (date (plist-get metadata :date))
         (date-string (when date
                       (format-time-string "%Y-%m-%d %H:%M"
                                         (seconds-to-time date))))
         (content-ref (elfeed-entry-content entry))
         (content (if (stringp content-ref)
                     content-ref
                   (elfeed-deref content-ref))))
    (format "# %s\n\n**Source:** %s  \n**Link:** <%s>  \n**Date:** %s\n\n---\n\n%s\n"
            title
            (or feed-title "Unknown")
            (or link "")
            (or date-string "Unknown")
            (or content "[No content]"))))

(defun elfeed-gpt-utils-export-entry-to-file (entry file)
  "Export ENTRY to FILE in markdown format."
  (with-temp-file file
    (insert (elfeed-gpt-utils-export-entry-as-markdown entry)))
  (message "Entry exported to %s" file))

;;; Batch processing utilities

(defun elfeed-gpt-utils-collect-entries-by-feed (feed-url)
  "Collect all entries from FEED-URL.
Returns a list of entries belonging to the specified feed."
  (elfeed-gpt-utils-filter-entries
   (lambda (entry)
     (string= (elfeed-feed-url (elfeed-entry-feed entry)) feed-url))))

(defun elfeed-gpt-utils-combine-entries (entries separator)
  "Combine content from multiple ENTRIES with SEPARATOR between them.
Returns a single string with all entry contents."
  (mapconcat
   (lambda (entry)
     (let* ((title (elfeed-entry-title entry))
            (content-ref (elfeed-entry-content entry))
            (content (if (stringp content-ref)
                        content-ref
                      (elfeed-deref content-ref))))
       (format "## %s\n\n%s" title (or content "[No content]"))))
   entries
   (concat "\n" separator "\n")))

;;; Statistics and analysis

(defun elfeed-gpt-utils-entry-stats (entry)
  "Calculate statistics for ENTRY.
Returns a plist with :word-count, :estimated-tokens, :has-images, etc."
  (let* ((content-ref (elfeed-entry-content entry))
         (content (if (stringp content-ref)
                     content-ref
                   (elfeed-deref content-ref)))
         (word-count (elfeed-gpt-utils-word-count content))
         (tokens (elfeed-gpt-utils-estimate-tokens content))
         (has-images (string-match-p "<img\\|!\\[" content))
         (links (elfeed-gpt-utils-extract-links content))
         (link-count (length links)))
    (list :word-count word-count
          :estimated-tokens tokens
          :has-images has-images
          :link-count link-count
          :links links)))

(defun elfeed-gpt-utils-display-entry-stats (entry)
  "Display statistics for ENTRY in the minibuffer."
  (interactive)
  (let* ((stats (elfeed-gpt-utils-entry-stats entry))
         (word-count (plist-get stats :word-count))
         (tokens (plist-get stats :estimated-tokens))
         (links (plist-get stats :link-count)))
    (message "Entry stats - Words: %d, Tokens: ~%d, Links: %d"
             word-count tokens links)))

(provide 'elfeed-gpt-utils)

;;; elfeed-gpt-utils.el ends here

;;; elfeed-gpt-chat.el --- GPT chat integration for Elfeed -*- lexical-binding: t; -*-

;; Copyright (C) 2025

;; Author: Claude Code
;; Keywords: convenience, news, feeds, ai
;; Package-Requires: ((emacs "27.1") (elfeed "3.4.2") (gptel "0.9.0"))
;; Version: 0.1.0
;; URL: https://github.com/skeeto/elfeed

;; This is free and unencumbered software released into the public domain.

;;; Commentary:

;; This package provides GPT-based chat integration for Elfeed RSS articles.
;; It allows you to interactively summarize, analyze, and discuss articles
;; using LLM models through GPTEL.

;; Usage:
;; 1. Select an article in elfeed-search-mode
;; 2. Press C-c C-s to open a GPT chat buffer
;; 3. Chat, summarize, or analyze the article content

;; Configuration:
;; (setq elfeed-gpt-default-model "gpt-4o")
;; (setq elfeed-gpt-summarize-on-open t)
;; (setq elfeed-gpt-system-prompt "Your custom system prompt...")

;;; Code:

(require 'elfeed)
(require 'elfeed-search)
(require 'elfeed-db)

;; Declare gptel functions to avoid warnings
(declare-function gptel-mode "gptel")
(declare-function gptel "gptel")
(declare-function gptel-send "gptel")

;;; Customization

(defgroup elfeed-gpt nil
  "GPT chat integration for Elfeed."
  :group 'elfeed
  :prefix "elfeed-gpt-")

(defcustom elfeed-gpt-default-model "gpt-4o"
  "Default LLM model to use for GPTEL chats.
This should be a model name supported by your GPTEL backend."
  :type 'string
  :group 'elfeed-gpt)

(defcustom elfeed-gpt-summarize-on-open nil
  "Automatically send a summary request when opening a chat.
If non-nil, immediately request a summary when the chat buffer opens.
If nil, wait for user input."
  :type 'boolean
  :group 'elfeed-gpt)

(defcustom elfeed-gpt-system-prompt
  "You are an expert assistant helping the user read, summarize, and analyze articles interactively.
- Always base your responses on the article content provided.
- When asked, summarize the article in clear bullet points.
- Answer user questions using only information from the article; if the article lacks the info, say so.
- Provide concise, logical analysis of arguments, including strengths, weaknesses, and notable insights.
- Engage in chat-style conversation if prompted, being helpful, insightful, and relevant.
- Avoid hallucinations, invented facts, or details not in the article.
- Present information clearly and structured for easy reading in Emacs buffers."
  "System prompt used for GPT chat sessions.
This prompt sets the context and behavior for how the AI assistant
interacts with article content."
  :type 'string
  :group 'elfeed-gpt)

(defcustom elfeed-gpt-buffer-name-format "*GPT: %s*"
  "Format string for GPT chat buffer names.
%s will be replaced with the article title."
  :type 'string
  :group 'elfeed-gpt)

(defcustom elfeed-gpt-initial-summary-prompt
  "Summarize this article in 3-5 bullet points highlighting the key arguments."
  "Initial prompt to send when `elfeed-gpt-summarize-on-open' is non-nil."
  :type 'string
  :group 'elfeed-gpt)

(defcustom elfeed-gpt-max-content-length 50000
  "Maximum length of article content to include in the chat context.
If the content exceeds this length, it will be truncated.
Set to nil to disable truncation."
  :type '(choice (const :tag "No limit" nil)
                 (integer :tag "Character limit"))
  :group 'elfeed-gpt)

(defcustom elfeed-gpt-strip-html t
  "Strip HTML tags from article content before sending to GPT.
If non-nil, attempts to convert HTML to readable text."
  :type 'boolean
  :group 'elfeed-gpt)

;;; Internal variables

(defvar elfeed-gpt--chat-buffers nil
  "List of active elfeed-gpt chat buffers.")

;;; Utility functions

(defun elfeed-gpt--get-entry-content (entry)
  "Extract and prepare content from ENTRY for GPT chat.
Handles content dereferencing, HTML stripping, and length limits."
  (let* ((content-ref (elfeed-entry-content entry))
         (content (if (stringp content-ref)
                      content-ref
                    (elfeed-deref content-ref)))
         (content-type (elfeed-entry-content-type entry)))
    ;; Strip HTML if requested and content is HTML
    (when (and elfeed-gpt-strip-html
               (eq content-type 'html))
      (setq content (elfeed-gpt--strip-html content)))
    ;; Truncate if needed
    (when (and elfeed-gpt-max-content-length
               (> (length content) elfeed-gpt-max-content-length))
      (setq content (concat (substring content 0 elfeed-gpt-max-content-length)
                            "\n\n[Content truncated...]")))
    content))

(defun elfeed-gpt--strip-html (html-string)
  "Remove HTML tags from HTML-STRING and return plain text.
This is a simple implementation that removes tags and decodes entities."
  (with-temp-buffer
    (insert html-string)
    ;; Remove script and style elements
    (goto-char (point-min))
    (while (re-search-forward "<\\(script\\|style\\)[^>]*>.*?</\\1>" nil t)
      (replace-match ""))
    ;; Remove HTML tags
    (goto-char (point-min))
    (while (re-search-forward "<[^>]+>" nil t)
      (replace-match " "))
    ;; Decode common HTML entities
    (goto-char (point-min))
    (while (re-search-forward "&\\([a-z]+\\|#[0-9]+\\|#x[0-9a-fA-F]+\\);" nil t)
      (let ((entity (match-string 1)))
        (replace-match
         (cond
          ((string= entity "lt") "<")
          ((string= entity "gt") ">")
          ((string= entity "amp") "&")
          ((string= entity "quot") "\"")
          ((string= entity "apos") "'")
          ((string= entity "nbsp") " ")
          ((string-match "^#\\([0-9]+\\)$" entity)
           (char-to-string (string-to-number (match-string 1 entity))))
          ((string-match "^#x\\([0-9a-fA-F]+\\)$" entity)
           (char-to-string (string-to-number (match-string 1 entity) 16)))
          (t ""))
         t t)))
    ;; Collapse multiple whitespace
    (goto-char (point-min))
    (while (re-search-forward "[ \t]+" nil t)
      (replace-match " "))
    ;; Collapse multiple newlines
    (goto-char (point-min))
    (while (re-search-forward "\n\n+" nil t)
      (replace-match "\n\n"))
    (string-trim (buffer-string))))

(defun elfeed-gpt--format-article-context (entry)
  "Format ENTRY into a context string for GPT chat."
  (let* ((title (elfeed-entry-title entry))
         (link (elfeed-entry-link entry))
         (feed (elfeed-entry-feed entry))
         (feed-title (and feed (elfeed-feed-title feed)))
         (date (elfeed-entry-date entry))
         (date-string (when date
                        (format-time-string "%Y-%m-%d %H:%M" (seconds-to-time date))))
         (content (elfeed-gpt--get-entry-content entry)))
    (format "# Article: %s\n\n**Feed:** %s\n**Date:** %s\n**Link:** %s\n\n---\n\n%s\n\n---\n\n"
            title
            (or feed-title "Unknown")
            (or date-string "Unknown")
            (or link "No link")
            (or content "[No content available]"))))

;;; Interactive commands

;;;###autoload
(defun elfeed-gpt-chat ()
  "Open a GPT chat buffer for the selected Elfeed article.
Uses GPTEL to create an interactive chat session where you can
summarize, analyze, or discuss the article content."
  (interactive)
  (unless (featurep 'gptel)
    (user-error "GPTEL package is not available. Please install it first"))
  (let* ((entry (elfeed-search-selected :single))
         (title (elfeed-entry-title entry))
         (chat-buffer-name (format elfeed-gpt-buffer-name-format
                                   (substring title 0 (min 60 (length title)))))
         (article-context (elfeed-gpt--format-article-context entry)))
    (unless entry
      (user-error "No entry selected"))
    ;; Create or switch to chat buffer
    (let ((buffer (get-buffer-create chat-buffer-name)))
      (with-current-buffer buffer
        ;; Clear buffer if it already exists
        (let ((inhibit-read-only t))
          (erase-buffer))
        ;; Insert article context
        (insert article-context)
        ;; Add system prompt instruction
        (insert "You can now chat about this article. ")
        (insert "Try commands like:\n")
        (insert "- \"Summarize in 3 bullet points\"\n")
        (insert "- \"What's the author's main argument?\"\n")
        (insert "- \"What counterpoints are missing?\"\n\n")
        ;; Enable gptel-mode
        (unless (eq major-mode 'gptel-mode)
          (gptel-mode))
        ;; Set buffer-local gptel settings
        (when (boundp 'gptel-system-prompt)
          (setq-local gptel-system-prompt elfeed-gpt-system-prompt))
        (when (boundp 'gptel-model)
          (setq-local gptel-model elfeed-gpt-default-model))
        ;; Track this buffer
        (add-to-list 'elfeed-gpt--chat-buffers buffer)
        ;; Add cleanup hook
        (add-hook 'kill-buffer-hook
                  (lambda ()
                    (setq elfeed-gpt--chat-buffers
                          (delq (current-buffer) elfeed-gpt--chat-buffers)))
                  nil t)
        ;; Move to end of buffer
        (goto-char (point-max))
        ;; Auto-summarize if requested
        (when elfeed-gpt-summarize-on-open
          (insert elfeed-gpt-initial-summary-prompt)
          (when (fboundp 'gptel-send)
            (gptel-send))))
      ;; Switch to the buffer
      (switch-to-buffer buffer)
      (message "GPT chat opened for: %s" title))))

;;;###autoload
(defun elfeed-gpt-quick-summarize ()
  "Quickly summarize the selected article without opening a chat buffer.
Displays the summary in the minibuffer or a temporary buffer."
  (interactive)
  (unless (featurep 'gptel)
    (user-error "GPTEL package is not available. Please install it first"))
  (let* ((entry (elfeed-search-selected :single))
         (title (elfeed-entry-title entry))
         (article-context (elfeed-gpt--format-article-context entry))
         (summary-buffer (get-buffer-create "*Elfeed GPT Summary*")))
    (unless entry
      (user-error "No entry selected"))
    (with-current-buffer summary-buffer
      (let ((inhibit-read-only t))
        (erase-buffer))
      (insert article-context)
      (insert "\n\n" elfeed-gpt-initial-summary-prompt)
      (unless (eq major-mode 'gptel-mode)
        (gptel-mode))
      (when (boundp 'gptel-system-prompt)
        (setq-local gptel-system-prompt elfeed-gpt-system-prompt))
      (when (boundp 'gptel-model)
        (setq-local gptel-model elfeed-gpt-default-model))
      (goto-char (point-max))
      (when (fboundp 'gptel-send)
        (gptel-send)))
    (display-buffer summary-buffer)
    (message "Generating summary for: %s" title)))

;;;###autoload
(defun elfeed-gpt-list-chats ()
  "List all active elfeed-gpt chat buffers."
  (interactive)
  (if elfeed-gpt--chat-buffers
      (let ((valid-buffers (cl-remove-if-not #'buffer-live-p
                                             elfeed-gpt--chat-buffers)))
        (setq elfeed-gpt--chat-buffers valid-buffers)
        (if valid-buffers
            (let ((buffer (completing-read "Switch to chat: "
                                          (mapcar #'buffer-name valid-buffers)
                                          nil t)))
              (switch-to-buffer buffer))
          (message "No active elfeed-gpt chat buffers")))
    (message "No active elfeed-gpt chat buffers")))

;;; Keybindings

;;;###autoload
(defun elfeed-gpt-setup-keybindings ()
  "Setup default keybindings for elfeed-gpt in elfeed-search-mode."
  (define-key elfeed-search-mode-map (kbd "C-c C-s") #'elfeed-gpt-chat)
  (define-key elfeed-search-mode-map (kbd "C-c C-S") #'elfeed-gpt-quick-summarize))

;; Auto-setup keybindings when loaded
;;;###autoload
(with-eval-after-load 'elfeed-search
  (elfeed-gpt-setup-keybindings))

(provide 'elfeed-gpt-chat)

;;; elfeed-gpt-chat.el ends here

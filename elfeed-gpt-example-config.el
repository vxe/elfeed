;;; elfeed-gpt-example-config.el --- Example configuration for elfeed-gpt -*- lexical-binding: t; -*-

;; This file contains example configurations for elfeed-gpt-chat.
;; Copy the sections you want to your init.el or Emacs configuration.

;;; Commentary:

;; This is an example configuration file showing different ways to set up
;; and customize the elfeed-gpt integration. Pick and choose what works
;; for your workflow.

;;; Code:

;; ============================================================================
;; BASIC CONFIGURATION
;; ============================================================================

;; Minimal setup with defaults
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :config
  (elfeed-gpt-setup-keybindings))

;; ============================================================================
;; RECOMMENDED CONFIGURATION
;; ============================================================================

;; Recommended settings for most users
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  ;; Use GPT-4o for better quality responses
  (elfeed-gpt-default-model "gpt-4o")

  ;; Auto-summarize articles when opening chat
  (elfeed-gpt-summarize-on-open t)

  ;; Reasonable content limit (50k chars ~= 13k words)
  (elfeed-gpt-max-content-length 50000)

  ;; Strip HTML for cleaner text
  (elfeed-gpt-strip-html t)

  :config
  (elfeed-gpt-setup-keybindings))

;; ============================================================================
;; ADVANCED CONFIGURATION
;; ============================================================================

;; Advanced setup with custom prompts and keybindings
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  (elfeed-gpt-default-model "gpt-4o")
  (elfeed-gpt-summarize-on-open t)
  (elfeed-gpt-max-content-length 50000)
  (elfeed-gpt-strip-html t)

  ;; Custom buffer naming
  (elfeed-gpt-buffer-name-format "*Article Analysis: %s*")

  ;; Custom summary prompt
  (elfeed-gpt-initial-summary-prompt
   "Provide a structured summary with:
1. Main thesis/argument
2. Key supporting points (3-5)
3. Notable insights or implications
4. Any weaknesses or limitations")

  ;; Custom system prompt for technical focus
  (elfeed-gpt-system-prompt
   "You are an expert technical analyst helping review technical articles.
When analyzing articles:
- Focus on technical accuracy, architecture, and implementation details
- Identify key innovations and trade-offs
- Highlight practical implications and applications
- Critique methodology and evidence
- Be precise and technical, but explain complex concepts clearly
- Always cite specific parts of the article when making claims
- If something is unclear or missing from the article, say so")

  :config
  (elfeed-gpt-setup-keybindings)

  ;; Additional custom keybindings
  (define-key elfeed-search-mode-map (kbd "C-c g") #'elfeed-gpt-chat)
  (define-key elfeed-search-mode-map (kbd "C-c s") #'elfeed-gpt-quick-summarize)
  (define-key elfeed-search-mode-map (kbd "C-c l") #'elfeed-gpt-list-chats))

;; ============================================================================
;; SPECIALIZED CONFIGURATIONS
;; ============================================================================

;; Configuration for Academic Papers
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  (elfeed-gpt-default-model "gpt-4o")
  (elfeed-gpt-summarize-on-open t)
  (elfeed-gpt-system-prompt
   "You are an academic research assistant analyzing scholarly articles.
Focus on:
- Research question and methodology
- Quality and strength of evidence
- Theoretical contributions and novelty
- Limitations and potential confounds
- Connections to related research
- Future research directions
Be rigorous, critical, and academically precise.")
  :config
  (elfeed-gpt-setup-keybindings))

;; Configuration for News Articles
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  (elfeed-gpt-default-model "gpt-4o")
  (elfeed-gpt-summarize-on-open t)
  (elfeed-gpt-system-prompt
   "You are a critical news analyst helping evaluate news articles.
Focus on:
- Distinguishing fact from opinion
- Identifying sources and their credibility
- Detecting bias and framing
- Noting missing context or perspectives
- Highlighting key factual claims
- Assessing evidence quality
Be balanced, objective, and thorough.")
  :config
  (elfeed-gpt-setup-keybindings))

;; Configuration for Quick Scanning (shorter responses)
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  (elfeed-gpt-default-model "gpt-4o")
  (elfeed-gpt-summarize-on-open t)
  (elfeed-gpt-initial-summary-prompt
   "In 3 bullet points, what are the most important takeaways?")
  (elfeed-gpt-system-prompt
   "You are a concise analyst. Provide brief, punchy summaries.
Focus only on the most important information.
Use bullet points and short sentences.
Avoid elaboration unless asked.")
  :config
  (elfeed-gpt-setup-keybindings))

;; ============================================================================
;; INTEGRATION WITH OTHER PACKAGES
;; ============================================================================

;; Integration with org-capture to save summaries
(use-package elfeed-gpt-chat
  :after (elfeed gptel org-capture)
  :custom
  (elfeed-gpt-default-model "gpt-4o")
  (elfeed-gpt-summarize-on-open t)

  :config
  (elfeed-gpt-setup-keybindings)

  ;; Add org-capture template for saving article summaries
  (add-to-list 'org-capture-templates
               '("a" "Article Summary" entry
                 (file+headline "~/org/articles.org" "Articles")
                 "* %^{Title}\n:PROPERTIES:\n:Source: %^{URL}\n:Date: %u\n:END:\n\n%?"
                 :empty-lines 1)))

;; Integration with embark for quick actions
(use-package elfeed-gpt-chat
  :after (elfeed gptel embark)
  :config
  (elfeed-gpt-setup-keybindings)

  ;; Add embark action for elfeed entries
  (defun embark-elfeed-gpt-chat (entry)
    "Open GPT chat for ENTRY via embark."
    (elfeed-gpt-chat))

  (with-eval-after-load 'embark
    (define-key embark-elfeed-entry-map (kbd "g") #'embark-elfeed-gpt-chat)))

;; ============================================================================
;; PERFORMANCE TUNING
;; ============================================================================

;; For very long articles or limited token budgets
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  ;; Use cheaper/faster model
  (elfeed-gpt-default-model "gpt-4o-mini")

  ;; Strict content limit
  (elfeed-gpt-max-content-length 20000)

  ;; Don't auto-summarize (save tokens)
  (elfeed-gpt-summarize-on-open nil)

  :config
  (elfeed-gpt-setup-keybindings))

;; For local LLMs (if using gptel with local backend)
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  ;; No content limit for local models
  (elfeed-gpt-max-content-length nil)

  ;; Auto-summarize is cheap with local models
  (elfeed-gpt-summarize-on-open t)

  ;; Simpler system prompt for smaller models
  (elfeed-gpt-system-prompt
   "Summarize articles clearly and answer questions based on the content provided.")

  :config
  (elfeed-gpt-setup-keybindings)

  ;; Configure gptel for local model (example with ollama)
  (setq gptel-backend
        (gptel-make-ollama "Ollama"
          :host "localhost:11434"
          :stream t
          :models '("llama3:latest")))
  (setq gptel-model "llama3:latest"))

;; ============================================================================
;; UTILITY FUNCTIONS
;; ============================================================================

;; Load utility functions
(require 'elfeed-gpt-utils)

;; Example: Export selected entry to markdown file
(defun my/elfeed-export-to-markdown ()
  "Export selected elfeed entry to a markdown file."
  (interactive)
  (let* ((entry (elfeed-search-selected :single))
         (title (elfeed-entry-title entry))
         (filename (concat "~/articles/"
                          (format-time-string "%Y%m%d-")
                          (replace-regexp-in-string "[^a-zA-Z0-9]" "-" title)
                          ".md")))
    (elfeed-gpt-utils-export-entry-to-file entry filename)))

;; Add to elfeed-search-mode
(with-eval-after-load 'elfeed-search
  (define-key elfeed-search-mode-map (kbd "C-c e") #'my/elfeed-export-to-markdown))

;; Example: Show entry statistics
(defun my/elfeed-show-stats ()
  "Display statistics for selected entry."
  (interactive)
  (let ((entry (elfeed-search-selected :single)))
    (when entry
      (elfeed-gpt-utils-display-entry-stats entry))))

(with-eval-after-load 'elfeed-search
  (define-key elfeed-search-mode-map (kbd "C-c i") #'my/elfeed-show-stats))

;; Example: Batch summarize recent unread articles
(defun my/elfeed-batch-summarize-unread ()
  "Summarize all recent unread articles."
  (interactive)
  (let* ((unread-entries (elfeed-gpt-utils-get-recent-entries
                         10
                         (lambda (entry)
                           (memq 'unread (elfeed-entry-tags entry)))))
         (combined (elfeed-gpt-utils-combine-entries
                   unread-entries
                   "\n\n---\n\n")))
    (with-current-buffer (get-buffer-create "*Elfeed Batch Summary*")
      (erase-buffer)
      (insert "# Recent Unread Articles Summary\n\n")
      (insert combined)
      (insert "\n\nPlease provide a brief summary of each article above.")
      (gptel-mode)
      (display-buffer (current-buffer)))))

;; ============================================================================
;; HOOKS AND AUTOMATION
;; ============================================================================

;; Auto-tag articles after summarizing
(defun my/elfeed-tag-after-chat ()
  "Add 'analyzed' tag to entries that have been chatted about."
  ;; This is a placeholder - you'd need to track which entries were analyzed
  ;; Could store this in buffer-local variable or entry metadata
  (message "Article analyzed!"))

;; Example: Log GPT interactions
(defvar my/elfeed-gpt-log-file "~/elfeed-gpt-log.org"
  "File to log GPT interactions.")

(defun my/elfeed-log-gpt-summary (entry summary)
  "Log ENTRY and SUMMARY to log file."
  (with-temp-buffer
    (insert (format "* %s\n" (elfeed-entry-title entry)))
    (insert (format ":PROPERTIES:\n:Date: %s\n:Link: %s\n:END:\n\n"
                   (format-time-string "%Y-%m-%d")
                   (elfeed-entry-link entry)))
    (insert summary)
    (insert "\n\n")
    (append-to-file (point-min) (point-max) my/elfeed-gpt-log-file)))

;; ============================================================================
;; MULTIPLE MODEL CONFIGURATIONS
;; ============================================================================

;; Quick switch between models
(defun my/elfeed-gpt-use-gpt4 ()
  "Switch to GPT-4 for high-quality analysis."
  (interactive)
  (setq elfeed-gpt-default-model "gpt-4o")
  (message "Using GPT-4o for elfeed-gpt"))

(defun my/elfeed-gpt-use-gpt4-mini ()
  "Switch to GPT-4-mini for faster, cheaper summaries."
  (interactive)
  (setq elfeed-gpt-default-model "gpt-4o-mini")
  (message "Using GPT-4o-mini for elfeed-gpt"))

;; Bind to keys in elfeed-search
(with-eval-after-load 'elfeed-search
  (define-key elfeed-search-mode-map (kbd "C-c m 4") #'my/elfeed-gpt-use-gpt4)
  (define-key elfeed-search-mode-map (kbd "C-c m m") #'my/elfeed-gpt-use-gpt4-mini))

;; ============================================================================
;; TROUBLESHOOTING HELPERS
;; ============================================================================

;; Function to test the integration
(defun my/test-elfeed-gpt ()
  "Test elfeed-gpt integration."
  (interactive)
  (message "Testing elfeed-gpt integration...")

  ;; Check if gptel is available
  (if (featurep 'gptel)
      (message "✓ GPTEL is loaded")
    (message "✗ GPTEL is not loaded"))

  ;; Check if elfeed-gpt-chat is available
  (if (featurep 'elfeed-gpt-chat)
      (message "✓ elfeed-gpt-chat is loaded")
    (message "✗ elfeed-gpt-chat is not loaded"))

  ;; Check keybindings
  (if (lookup-key elfeed-search-mode-map (kbd "C-c C-s"))
      (message "✓ Keybinding C-c C-s is set")
    (message "✗ Keybinding C-c C-s is not set"))

  ;; Check configuration
  (message "Current model: %s" elfeed-gpt-default-model)
  (message "Auto-summarize: %s" elfeed-gpt-summarize-on-open)
  (message "Max content length: %s"
           (or elfeed-gpt-max-content-length "unlimited"))

  (message "Test complete. Check *Messages* buffer for results."))

;; ============================================================================
;; END OF EXAMPLE CONFIGURATION
;; ============================================================================

(provide 'elfeed-gpt-example-config)

;;; elfeed-gpt-example-config.el ends here

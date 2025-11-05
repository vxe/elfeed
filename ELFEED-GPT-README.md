# Elfeed GPT Chat Extension

**Transform your RSS reading experience with AI-powered summarization and analysis**

---

## 🧭 Overview

The Elfeed GPT Chat Extension integrates Elfeed RSS articles with GPT-based chat (via GPTEL), allowing interactive summarization and Q&A from within Emacs.

When triggered, it:
1. Extracts the Elfeed entry (title + content)
2. Creates a new GPTEL buffer
3. Inserts the article context into that buffer
4. Enables `gptel-mode` so you can chat directly

This transforms Elfeed into a "research cockpit" for reading + discussion.

---

## ✨ Features

- **One-Key Article Chat**: Press `C-c C-s` in elfeed-search to open a GPT chat
- **Automatic Summarization**: Optionally auto-summarize articles on open
- **Smart Content Processing**: HTML stripping, content length limits, token estimation
- **Multiple Chat Sessions**: Keep multiple article chats open simultaneously
- **Rich Metadata**: Includes article title, date, feed, and link in context
- **Quick Summary**: `C-c C-S` for instant summary without opening full chat
- **Utility Functions**: Export entries, combine multiple articles, analyze content stats
- **Customizable Prompts**: Configure system prompts and behavior to your needs

---

## 📦 Installation

### Prerequisites

1. **Emacs 27.1+**
2. **Elfeed 3.4.2+** - RSS/Atom feed reader
3. **GPTEL 0.9.0+** - GPT interface for Emacs

### Install GPTEL

```elisp
;; Using straight.el
(straight-use-package 'gptel)

;; Using use-package with quelpa
(use-package gptel
  :ensure t)
```

Configure GPTEL with your API key:

```elisp
(setq gptel-api-key "your-api-key-here")
;; Or use auth-source:
(setq gptel-api-key (auth-source-pick-first-password :host "api.openai.com"))
```

### Install Elfeed-GPT

Add the files to your load path:

```elisp
;; Add to your init.el
(add-to-list 'load-path "/path/to/elfeed")
(require 'elfeed-gpt-chat)
```

Or with `use-package`:

```elisp
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :config
  (elfeed-gpt-setup-keybindings))
```

---

## ⚙️ Configuration

### Basic Configuration

```elisp
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  ;; Choose your preferred model
  (elfeed-gpt-default-model "gpt-4o")

  ;; Auto-summarize when opening chat
  (elfeed-gpt-summarize-on-open t)

  ;; Maximum content length (characters)
  (elfeed-gpt-max-content-length 50000)

  ;; Strip HTML tags for cleaner text
  (elfeed-gpt-strip-html t)

  :config
  (elfeed-gpt-setup-keybindings))
```

### Customizing the System Prompt

The system prompt controls how GPT interacts with articles:

```elisp
(setq elfeed-gpt-system-prompt
      "You are an expert assistant helping analyze technical articles.
Focus on:
- Technical accuracy and key insights
- Practical implications and applications
- Critical analysis of claims and methodology
- Connections to related concepts
Be concise and technical. Avoid unnecessary elaboration.")
```

### Advanced Configuration

```elisp
(use-package elfeed-gpt-chat
  :after (elfeed gptel)
  :custom
  ;; Custom buffer naming
  (elfeed-gpt-buffer-name-format "*Article Chat: %s*")

  ;; Custom initial summary prompt
  (elfeed-gpt-initial-summary-prompt
   "Provide a technical summary with 3 key takeaways and implications.")

  ;; Disable HTML stripping for feeds with good formatting
  (elfeed-gpt-strip-html nil)

  :config
  (elfeed-gpt-setup-keybindings)

  ;; Custom keybindings
  (define-key elfeed-search-mode-map (kbd "C-c g") #'elfeed-gpt-chat)
  (define-key elfeed-search-mode-map (kbd "C-c s") #'elfeed-gpt-quick-summarize)
  (define-key elfeed-search-mode-map (kbd "C-c l") #'elfeed-gpt-list-chats))
```

---

## 🚀 Usage

### Basic Workflow

1. **Open Elfeed**: `M-x elfeed`
2. **Navigate to an article** in the search buffer
3. **Start a chat**: Press `C-c C-s` (or your custom binding)
4. **Interact with the AI**:
   ```
   summarize this in 3 bullet points
   what's the author's main argument?
   what counterpoints are missing?
   explain this concept in simpler terms
   ```

### Quick Summary

For a fast summary without opening a full chat:

1. Select an article
2. Press `C-c C-S`
3. View the summary in a temporary buffer

### Managing Multiple Chats

```elisp
M-x elfeed-gpt-list-chats
```

Switch between active chat buffers.

### Example Prompts

| Task | Prompt Example |
|------|----------------|
| **Summarize** | "Summarize this article in 3-5 bullet points" |
| **Analyze** | "What are the strengths and weaknesses of this argument?" |
| **Extract** | "List all the main claims made in this article" |
| **Compare** | "How does this relate to [concept/technology]?" |
| **Critique** | "What evidence does the author provide? Is it convincing?" |
| **Explain** | "Explain the technical concepts mentioned for a beginner" |

---

## 🔧 Utility Functions

### Content Analysis

```elisp
;; Get entry statistics
(elfeed-gpt-utils-entry-stats entry)
;; Returns: (:word-count 1500 :estimated-tokens 1950 :link-count 5 ...)

;; Display stats in minibuffer
(elfeed-gpt-utils-display-entry-stats entry)
```

### Export

```elisp
;; Export entry as markdown
(elfeed-gpt-utils-export-entry-as-markdown entry)

;; Export to file
(elfeed-gpt-utils-export-entry-to-file entry "~/article.md")
```

### Batch Processing

```elisp
;; Combine multiple entries
(elfeed-gpt-utils-combine-entries entries "\n---\n")

;; Get recent entries
(elfeed-gpt-utils-get-recent-entries 10)

;; Filter entries by predicate
(elfeed-gpt-utils-filter-entries
  (lambda (entry)
    (memq 'unread (elfeed-entry-tags entry))))
```

---

## 🎛️ Customization Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `elfeed-gpt-default-model` | `"gpt-4o"` | LLM model to use |
| `elfeed-gpt-summarize-on-open` | `nil` | Auto-summarize on chat open |
| `elfeed-gpt-system-prompt` | See above | System context for chat |
| `elfeed-gpt-buffer-name-format` | `"*GPT: %s*"` | Chat buffer naming |
| `elfeed-gpt-initial-summary-prompt` | See code | Initial summary prompt |
| `elfeed-gpt-max-content-length` | `50000` | Max content chars (nil for unlimited) |
| `elfeed-gpt-strip-html` | `t` | Strip HTML tags from content |

---

## 📝 System Prompt Guide

The system prompt defines how the AI assistant behaves. Here's the default:

```elisp
(setq elfeed-gpt-system-prompt
      "You are an expert assistant helping the user read, summarize, and analyze articles interactively.
- Always base your responses on the article content provided.
- When asked, summarize the article in clear bullet points.
- Answer user questions using only information from the article; if the article lacks the info, say so.
- Provide concise, logical analysis of arguments, including strengths, weaknesses, and notable insights.
- Engage in chat-style conversation if prompted, being helpful, insightful, and relevant.
- Avoid hallucinations, invented facts, or details not in the article.
- Present information clearly and structured for easy reading in Emacs buffers.")
```

### Specialized Prompts

**For Technical Articles:**
```elisp
(setq elfeed-gpt-system-prompt
      "You are a technical expert analyzing technical articles.
Focus on architecture, implementation details, performance implications, and trade-offs.
Provide code examples when relevant. Be precise and technical.")
```

**For Academic Papers:**
```elisp
(setq elfeed-gpt-system-prompt
      "You are an academic research assistant.
Focus on methodology, evidence quality, theoretical framework, and contributions.
Highlight limitations and suggest related research directions.")
```

**For News Articles:**
```elisp
(setq elfeed-gpt-system-prompt
      "You are a critical news analyst.
Focus on fact vs. opinion, source credibility, bias, and context.
Provide balanced analysis and identify missing perspectives.")
```

---

## 🔌 Keybindings

Default keybindings in `elfeed-search-mode`:

| Key | Function | Description |
|-----|----------|-------------|
| `C-c C-s` | `elfeed-gpt-chat` | Open GPT chat for selected article |
| `C-c C-S` | `elfeed-gpt-quick-summarize` | Quick summary in temp buffer |

Additional commands (no default binding):

| Function | Description |
|----------|-------------|
| `elfeed-gpt-list-chats` | List and switch between active chats |

---

## 🧩 Architecture

### File Structure

```
elfeed/
├── elfeed-gpt-chat.el    # Main integration module
├── elfeed-gpt-utils.el   # Utility functions
└── ELFEED-GPT-README.md  # This file
```

### Data Flow

```
User Action → elfeed-gpt-chat
    ↓
Extract Entry → Get title, content, metadata
    ↓
Format Context → Markdown-formatted article
    ↓
Create Buffer → GPTEL buffer with context
    ↓
Enable gptel-mode → Ready for chat
    ↓
Optional: Auto-summarize → Send initial prompt
```

---

## 🐛 Troubleshooting

### GPTEL Not Available

**Error:** "GPTEL package is not available"

**Solution:**
```elisp
;; Ensure GPTEL is installed and loaded
(require 'gptel)
(setq gptel-api-key "your-key")
```

### No Content Available

**Issue:** Article shows "[No content available]"

**Causes:**
- Feed provides only titles/links (common in some feeds)
- Content is behind a paywall
- Content needs to be fetched separately

**Solution:**
- Open the article in browser first (`b` in elfeed)
- Use `elfeed-show-entry` to view full content
- Some feeds require full content fetching (see Elfeed docs)

### Content Truncated

**Issue:** Long articles get cut off

**Solution:**
```elisp
;; Increase or remove limit
(setq elfeed-gpt-max-content-length 100000)  ; 100k chars
(setq elfeed-gpt-max-content-length nil)     ; No limit
```

### HTML Tags in Content

**Issue:** Raw HTML appears in chat

**Solution:**
```elisp
;; Enable HTML stripping (default is t)
(setq elfeed-gpt-strip-html t)
```

---

## 🚧 Future Enhancements

Potential features for future versions:

| Feature | Description | Status |
|---------|-------------|--------|
| **Streaming Summaries** | Real-time streaming responses | Planned |
| **Org Capture Integration** | Save summaries to Org files | Planned |
| **Tag Management** | Add `:summarized:` tags automatically | Planned |
| **Multi-Article Context** | Combine several articles in one chat | Planned |
| **Embedding Search** | Semantic search across articles | Exploring |
| **Custom Backends** | Support for local LLMs (llama.cpp, ollama) | Exploring |
| **Chat History** | Persist chat sessions | Planned |
| **Export Chat** | Save conversations to files | Planned |

---

## 📜 License

MIT License - Same as GPTEL and Elfeed core.

This is free and unencumbered software released into the public domain.

---

## 🙏 Credits

- **Elfeed**: Christopher Wellons (@skeeto)
- **GPTEL**: Karthik Chikmagalur
- **Integration**: Created with Claude Code

---

## 📚 See Also

- [Elfeed Documentation](https://github.com/skeeto/elfeed)
- [GPTEL Documentation](https://github.com/karthink/gptel)
- [Org Capture](https://orgmode.org/manual/Capture.html) for saving summaries

---

## ✅ Quick Reference

### Installation
```elisp
(require 'elfeed-gpt-chat)
(elfeed-gpt-setup-keybindings)
```

### Basic Use
1. Select article in Elfeed
2. Press `C-c C-s`
3. Chat with AI about the article

### Configuration
```elisp
(setq elfeed-gpt-default-model "gpt-4o")
(setq elfeed-gpt-summarize-on-open t)
(setq elfeed-gpt-system-prompt "Your custom prompt...")
```

---

**Happy Reading & Analyzing! 📖🤖**

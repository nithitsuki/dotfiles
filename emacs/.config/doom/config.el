;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;;; ============================================================================
;;; SHARED DESKTOP / TERMUX CONFIG
;;; ============================================================================

;; This config is shared between the desktop and a phone running Emacs under
;; Termux, where the install is for journaling only: no LSP, no language
;; tooling, no external compilers.  Every guard below is a no-op on the desktop.
;;
;; Detection must not depend on `TERMUX_VERSION' alone: Termux only exports it
;; to shells it starts itself, so an Emacs launched over ssh or from another
;; app sees a clean environment.  The data directory is the stable signal, and
;; it is the same test init.el and packages.el inline.
;;
;; init.el loads before this file, so it cannot use this variable.  It inlines
;; that test in its module `:if' forms instead.
(defvar my/termux-p (or (getenv "TERMUX_VERSION")
                        (file-exists-p "/data/data/com.termux"))
  "Non-nil when running inside Termux on Android.")

;; Org lives in the folder Syncthing shares with the desktop.  On Android that
;; is the FUSE view of shared storage, which is only readable once Termux has
;; "All files access"; fall back to private storage so Emacs still starts if it
;; does not.
(defvar my/org-directory
  (let ((shared "/storage/emulated/0/Documents/org/"))
    (if (and my/termux-p (file-directory-p shared))
        shared
      "~/Documents/org/"))
  "Directory holding org files on this machine.")

;;; ============================================================================
;;; GENERAL SETTINGS
;;; ============================================================================

(setq confirm-kill-emacs nil)
(setq display-line-numbers-type t)
(setq-default line-spacing 2)

;;; ============================================================================
;;; KEYBINDINGS
;;; ============================================================================

;; Evil escape
(setq evil-escape-key-sequence "jk")
(map! :i (kbd "C-[") #'evil-normal-state)
(map! :i (kbd "C-]") #'evil-normal-state) ; overshoot guard for C-[

;;; ============================================================================
;;; UI / APPEARANCE
;;; ============================================================================

;; Theme & fonts
(setq doom-theme 'doom-1337)
;; Use Noto Sans on Linux/macOS; Windows uses an installed Nerd Font (Windows
;; exposes Nerd Fonts v3's abbreviated names). Emacs errors on GUI frames if the
;; requested family is not installed.
;;
;; Termux has no GUI frames and no fontconfig family of that name; the terminal
;; supplies the typeface (see ~/.termux/font.ttf).  A `font-spec' there would
;; only risk an error, so skip the whole block on Termux.
(unless my/termux-p
  (let ((my/font-family (if (featurep :system 'windows) "JetBrainsMono NFM" "Noto Sans")))
    (setq doom-font (font-spec :family my/font-family :size 14)
          doom-variable-pitch-font (font-spec :family my/font-family :size 16))))

;; Nerd Font icons (doom-modeline's nf-md-* Material Design glyphs, treemacs,
;; …).  nerd-icons defaults to "Symbols Nerd Font Mono", which is not
;; installed, so point it at the Nerd Font we have; the icon face reads this
;; variable at render time.  Also map the Supplementary Private Use planes
;; (where Nerd Fonts v3 keeps nf-md-*) in the default fontset as a fallback
;; for anything else that draws PUA glyphs.
;; Nerd Fonts v3 abbreviates family names so they fit Windows' 31-character
;; family limit.  fontconfig (Linux) exposes the typographic name, but Emacs's
;; w32 backend only sees the abbreviated one, so pick per platform.
(setq nerd-icons-font-family
      (if (featurep :system 'windows)
          "JetBrainsMono NFM"                 ; i.e. "… Nerd Font Mono"
        "JetBrainsMono Nerd Font Mono"))

;; Braille patterns (U+2800–U+28FF) — used by the Kasane Teto dashboard
;; banner. Noto Sans has no Braille glyphs, and the Symbols 2 fallback has
;; different cell geometry; keep Braille on the installed monospace Nerd Font.
;; Run this after Doom's ui/unicode module (which calls unicode-fonts-setup
;; from after-setting-font-hook and would otherwise override the mapping).
(defun my/use-nerd-font-for-braille ()
  "Use the monospace Nerd Font for Braille patterns."
  (when (and (not my/termux-p) (fboundp 'set-fontset-font))
    (set-fontset-font t '(#x2800 . #x28ff) nerd-icons-font-family)))

(add-hook 'after-setting-font-hook #'my/use-nerd-font-for-braille 50)
;; `set-fontset-font' only exists in builds with a GUI font backend, so this
;; must also be gated on `fboundp' for a terminal-only Emacs.
(unless (or my/termux-p (not (fboundp 'set-fontset-font)))
  (dolist (range '((#xf0000 . #xffffd)        ; Plane 15 PUA — nf-md-*
                   (#x100000 . #x10fffd)))    ; Plane 16 PUA
    (set-fontset-font t range nerd-icons-font-family nil 'prepend)))

;; Frame transparency.  Terminal frames have no alpha channel, and Termux's
;; terminal sets its own background, so skip this there rather than pushing a
;; frame parameter that cannot apply.
(unless my/termux-p
  (add-to-list 'default-frame-alist '(alpha-background . 85))
  (set-frame-parameter nil 'alpha-background 85))

;; Terminal transparency — clear bg in non-GUI frames
(defun on-after-init ()
  (unless (display-graphic-p (selected-frame))
    (set-face-background 'default "unspecified-bg" (selected-frame))
    (set-face-background 'minibuffer "unspecified-bg" (selected-frame))
    (set-face-background 'header-line "unspecified-bg" (selected-frame))))
;; (add-hook 'window-set
;;            p-hook #'on-after-init)

;; Centering / margins.  perfect-margin pads the frame to a fixed visible width,
;; which on a phone-sized terminal just wastes the few columns available.
(unless my/termux-p
  (use-package! perfect-margin
    :config
    (after! doom-modeline
      (setq mode-line-right-align-edge 'right-fringe))
    (perfect-margin-mode t)
    (setq perfect-margin-visible-width 98)))

;;; ============================================================================
;;; ORG MODE
;;; ============================================================================

;;; start scratch buffers in org mode by default
(setq initial-major-mode 'org-mode)
(setq doom-scratch-initial-major-mode 'org-mode)

;;; org-directory for agenda and stuff
(after! org
  (setq org-directory my/org-directory)
  ;;(setq org-startup-with-latex-preview t)
  ;; Termux has no TeX toolchain and no dvisvgm, so leave the process and the
  ;; preview sizing advice alone there (the phone is for journaling).
  (unless my/termux-p
    (setq org-preview-latex-default-process 'dvisvgm))

  ;; --- inline images -------------------------------------------------------
  ;; Inline images need a graphics-capable frame; on a terminal they are pure
  ;; overhead, so the phone skips them (the toggle keybind stays available).
  (unless my/termux-p
    ;; Show linked images inline when a file opens.
    (setq org-startup-with-inline-images t)
    ;; Cap inline-image width so big figures don't blow out the frame.
    (setq org-image-actual-width 600))
  ;; Keybind: toggle inline images in the current buffer.
  (map! :map org-mode-map
        :localleader
        "Ti" #'org-toggle-inline-images)

  ;; --- LaTeX preview size -------------------------------------------------
  ;; A flat :scale 0.5 made previews tiny.  Fragments are typeset as a 10pt
  ;; LaTeX document, and org renders them at
  ;;   px = <process :image-size-adjust> * :scale * display-dpi * 10pt / 72.27
  ;; (dvisvgm's adjust is 1.7; your display reports ~76dpi while Emacs sizes
  ;; the 14px Noto Sans font against a 96dpi assumption).  So instead of a magic
  ;; constant, derive :scale from the actual default-face pixel size each time
  ;; previews are rendered — they always match the buffer text, and track
  ;; font-size changes automatically.
  (defcustom my/org-latex-preview-magnify 1.5
    "Extra multiplier for LaTeX preview size (SVGs render small)."
    :type 'number :group 'org)

  (defun my/org-latex-preview-scale ()
    "Scale LaTeX preview images to match the default face's pixel size,
times `my/org-latex-preview-magnify', tracking buffer text zoom."
    (let* ((px (ignore-errors (aref (font-info (face-font 'default)) 2)))
           (dpi (ignore-errors (org--get-display-dpi)))
           ;; `face-font' returns the BASE font, blind to buffer text zoom
           ;; (`text-scale-mode' remaps faces), so account for zoom here —
           ;; otherwise previews shrink relative to text as you zoom in.
           (text-mult (if (bound-and-true-p text-scale-mode)
                          (expt (or text-scale-mode-step 1.2)
                                (or text-scale-mode-amount 0))
                        1.0))
           (adjust (car (or (plist-get
                             (cdr (assq org-preview-latex-default-process
                                        org-preview-latex-process-alist))
                             :image-size-adjust)
                            '(1.0 . 1.0)))))
      (if (and (numberp px) (> px 0) (numberp dpi) (> dpi 0)
               (numberp adjust) (> adjust 0))
          (* my/org-latex-preview-magnify
             (/ (* 72.27 px) (* 10.0 dpi adjust)))
        (* my/org-latex-preview-magnify 1.0))))

  (unless my/termux-p
    (advice-add 'org-format-latex :before
                (lambda (&rest _)
                  (plist-put org-format-latex-options
                             :scale (my/org-latex-preview-scale))))))
;; --- Agenda ------------------------------------------------------------------

(org-super-agenda-mode 1)
(setq org-agenda-files (list org-directory))

;; --- Journaling --------------------------------------------------------------
;; One file, org's standard datetree, appended by `org-capture' (template "j").
;; `org-journal' cannot do this: it parses the date out of each filename.
;; `:unnarrowed' shows the whole file during a capture, so the journal stays
;; scrollable.  Org narrows to the new entry by default.
(setq org-capture-templates
      `(("j" "Journal Entry" entry
         (file+olp+datetree ,(expand-file-name "Journal.org" my/org-directory))
         "* %<%H:%M>\n%?"
         :empty-lines 1
         :unnarrowed t)))

;; The home-screen shortcut asks for this to be set before starting a capture;
;; finishing or aborting then closes the client frame so the phone goes back to
;; the launcher instead of leaving a terminal open.
(defvar my/capture-return-home nil
  "When non-nil, delete the client frame after a journal capture.")

(defun my/journal-capture-finish (&rest _)
  (when my/capture-return-home
    (setq my/capture-return-home nil)
    (delete-frame)))

(advice-add 'org-capture-finalize :after #'my/journal-capture-finish)
(advice-add 'org-capture-kill :after #'my/journal-capture-finish)

;; A capture opened from a fresh client frame otherwise splits the screen with
;; whatever was there (the dashboard).  `org-capture' displays its buffer with an
;; explicit split action, so override the action for that one call: the
;; overriding action outranks both `display-buffer-alist' and the explicit one.
(defun my/capture-full-frame (fn &rest args)
  (let ((display-buffer-overriding-action '(display-buffer-full-frame)))
    (apply fn args)))

(advice-add 'org-capture-place-template :around #'my/capture-full-frame)

;; --- Journaling ergonomics (Termux) ------------------------------------------
;; The phone is a journaling device: one narrow terminal, a soft keyboard, and
;; no window system.  These settings make org comfortable there.  The block is
;; skipped on the desktop, so desktop behaviour is unchanged.
(when my/termux-p
  ;; `org-directory' is the Syncthing-shared folder (see `my/org-directory').
  ;; `org-agenda-files' points at the whole directory, so create it now: org
  ;; signals an error for an agenda directory that does not exist.
  (make-directory my/org-directory t)
  (setq org-startup-indented t
        org-hide-emphasis-markers t)
  ;; Long journal sentences must wrap at the frame edge, not scroll off the side
  ;; of a phone-sized terminal.  `word-wrap' is a `local-variable-if-set', so it
  ;; needs `setq-default' to reach buffers created later.
  (setq-default word-wrap t)
  ;; Shared storage is a FUSE mount watched by Syncthing: lock files would sync
  ;; as clutter or conflicts, and autosaves/backups belong on private storage.
  ;; The directories must exist, or Emacs errors on the first auto-save.
  (let ((auto-save-dir (expand-file-name "auto-save/" doom-local-dir))
        (backup-dir (expand-file-name "backups/" doom-local-dir)))
    (make-directory auto-save-dir t)
    (make-directory backup-dir t)
    (setq create-lockfiles nil
          backup-by-copying t
          backup-directory-alist `(("." . ,backup-dir))
          auto-save-file-name-transforms `((".*" ,auto-save-dir t))))
  ;; Doom's :os tty module does not enable xclip on Android, but xclip.el has a
  ;; Termux backend (`termux-clipboard-get/set'), so enable it when that helper
  ;; exists.  With no helper at all, turn selections off to avoid errors.
  (if (or (executable-find "termux-clipboard-get")
          (executable-find "xclip"))
      (when (require 'xclip nil t)
        (xclip-mode 1))
    (setq select-enable-clipboard nil
          select-enable-primary nil))
  (after! org
    (add-hook 'org-mode-hook #'visual-line-mode)))

;; Global super-agenda groups — applies to TODO list, daily agenda, etc.
(setq org-super-agenda-groups
      '((:name "Overdue"
         :deadline past
         :face (:foreground "#ff5555" :weight bold))
        (:name "Upcoming Deadlines"
         :deadline future)
        (:name "Scheduled"
         :scheduled future)
        (:name "Next Actions"
         :todo "NEXT")
        (:name "Critical "
         :priority "A")
        (:name "Severe "
         :priority "B")
        (:name "High "
         :priority "C")
        (:name "Waiting"
         :todo "WAITING")
        (:name "Medium "
         :priority "D")
        (:name "Low "
         :priority<= "E")
        (:name "Other Items"
         :anything t)))

;; Clean prefix: category + relative date
(defun my/agenda-date-prefix ()
  "Return relative days until deadline or scheduled date."
  (let* ((dl (org-entry-get (point) "DEADLINE"))
         (sc (org-entry-get (point) "SCHEDULED"))
         (ts (or dl sc)))
    (if ts
        (let* ((days (- (org-time-string-to-absolute ts)
                        (org-today))))
          (cond ((< days 0)
                 (if (= (abs days) 1)
                     "1 day ago"
                   (format "%d days ago" (abs days))))
                ((= days 0) "Today")
                ((= days 1) "In 1 day")
                (t (format "In %d days" days))))
      "")))

(setq org-agenda-prefix-format
      '((agenda . " %i   %(my/agenda-date-prefix)   ")
        (todo   . " %i   %(my/agenda-date-prefix)   ")
        (tags   . " %i   %(my/agenda-date-prefix)   ")
        (search . " %i")))

;; Show deadline/scheduled info inline with the item
(setq org-agenda-deadline-leaders '("!!! " "In %2dd: " "%2dd ago: ")
      org-agenda-scheduled-leaders '("" "Sched.%2dx: "))

;; Cleaner agenda appearance
(setq org-agenda-block-separator "\n─────────────────────────────────────────────────────────────"
      org-agenda-tags-column -80
      org-agenda-compact-blocks t
      org-agenda-start-with-log-mode nil
      org-agenda-skip-unavailable-files t
      org-agenda-skip-scheduled-if-done t
      org-agenda-skip-deadline-if-done t
      org-agenda-include-deadlines t
      org-deadline-warning-days 14
      org-agenda-span 14
      org-agenda-start-on-weekday nil
      org-agenda-start-day nil)

;; Show scheduled events (non-TODO) in agenda views
(setq org-agenda-entry-types '(:deadline :scheduled :timestamp :sexp)
      org-agenda-todo-list-sublevels t)

;; "e" for Everything — like TODO view but includes non-TODO scheduled items
(setq org-agenda-custom-commands
      '(("e" "Everything (TODOs + Events)"
         ((alltodo ""
                   ((org-agenda-overriding-header "All Tasks")
                    (org-agenda-sorting-strategy '(deadline-up scheduled-up priority-down))))
          (tags "SCHEDULED>=\"<today>\""
                ((org-agenda-overriding-header "\nUpcoming Events (non-TODO)")
                 (org-agenda-sorting-strategy '(scheduled-up))
                 (org-agenda-skip-function
                  '(org-agenda-skip-entry-if 'todo '("TODO" "NEXT" "WAITING" "DONE" "CANCELLED")))))))))

;; --- Priorities (A–F) --------------------------------------------------------

(defface org-priority-face-a '((t :foreground "#ff5555" :weight bold)) "Priority A")
(defface org-priority-face-b '((t :foreground "#ffb86c" :weight bold)) "Priority B")
(defface org-priority-face-c '((t :foreground "#f1fa8c" :weight bold)) "Priority C")
(defface org-priority-face-d '((t :foreground "#50fa7b" :weight bold)) "Priority D")
(defface org-priority-face-e '((t :foreground "#8be9fd" :weight bold)) "Priority E")
(defface org-priority-face-f '((t :foreground "#6272a4" :weight bold)) "Priority F")

(after! org
  (setq org-priority-highest ?A
        org-priority-lowest  ?F
        org-priority-default ?D)

  (setq org-priority-faces
        '((?A . org-priority-face-a)
          (?B . org-priority-face-b)
          (?C . org-priority-face-c)
          (?D . org-priority-face-d)
          (?E . org-priority-face-e)
          (?F . org-priority-face-f)))

  (setq org-fontify-whole-heading-line t)

  ;; Make priority colors work in agenda view
  (setq org-agenda-fontify-priorities 'cookies))

;; Prevent Doom's theme from overriding priority colors
(custom-set-faces!
  '(org-priority :inherit nil :foreground nil)
  '(org-agenda-structure :inherit nil))

;; --- Org keybindings ---------------------------------------------------------

(map! :after org
      :map org-mode-map
      :localleader

      (:prefix ("p" . "priority")
       :desc "Critical"    "a" (lambda () (interactive) (org-priority ?A))
       :desc "Severe"      "b" (lambda () (interactive) (org-priority ?B))
       :desc "High"        "c" (lambda () (interactive) (org-priority ?C))
       :desc "Medium"      "d" (lambda () (interactive) (org-priority ?D))
       :desc "Minor"       "e" (lambda () (interactive) (org-priority ?E))
       :desc "Unimportant" "f" (lambda () (interactive) (org-priority ?F)))

      (:prefix ("j" . "jira size/effort")
       :desc "XS (Tiny)"     "x" (lambda () (interactive) (org-toggle-tag "XS"))
       :desc "S  (Small)"    "s" (lambda () (interactive) (org-toggle-tag "SM"))
       :desc "M  (Medium)"   "m" (lambda () (interactive) (org-toggle-tag "MD"))
       :desc "L  (Large)"    "l" (lambda () (interactive) (org-toggle-tag "LG"))
       :desc "XL (Epic)"     "X" (lambda () (interactive) (org-toggle-tag "XL"))
       :desc "XXL(Massive)"  "z" (lambda () (interactive) (org-toggle-tag "XXL"))))

;; --- Journal keybinding ------------------------------------------------------
;; Org-capture's stock template does the work; this just keeps the key the old
;; org-journal entry used.
(map! :leader "n j j" (cmd! (org-capture nil "j")))

;; --- Redacted view -----------------------------------------------------------
;; `redacted-mode' leaves the buffer text intact and swaps displayed glyphs via
;; `buffer-display-table'.  Its table stops at the highest Lu/Ll code point
;; (U+1E943), so emoji, CJK Extension B and tag characters would display in the
;; clear; give the table a default glyph for every remaining code point.  The
;; stock mode also nils `buffer-display-table' on exit, dropping whatever
;; another mode (e.g. `whitespace-mode') installed, so save and restore it.
(use-package! redacted
  :commands redacted-mode
  :init
  (declare-function redacted-mode "redacted")
  (declare-function org-capture-get "org-capture")
  (defvar redacted-mode)
  (defvar redacted-mode-table)
  (defvar redacted-mode--max-letter-char-code)
  (defun my/redacted-journal-capture ()
    "Mask the buffer opened by the \"j\" journal capture template."
    (when (equal "j" (org-capture-get :key t))
      (redacted-mode +1)))
  (add-hook 'org-capture-mode-hook #'my/redacted-journal-capture)
  :config
  ;; In Emacs 31 `t' as the RANGE of `set-char-table-range' means every
  ;; character (overwriting the table's own entries), while `nil' means the
  ;; fallback value.  Extend the explicit range instead, so the computed
  ;; entries for spaces, newlines and lower-case letters stay intact.
  (set-char-table-range redacted-mode-table
                        (cons (1+ redacted-mode--max-letter-char-code) #x10FFFF)
                        [?\u2586])

  (defvar-local my/redacted--previous-display-table nil
    "Display table active before `redacted-mode' was enabled.")

  (defun my/redacted--toggle (orig &rest args)
    "Around ORIG (`redacted-mode'), preserve `buffer-display-table'."
    (let ((was-on redacted-mode)
          (saved buffer-display-table))
      (prog1 (apply orig args)
        (cond ((and (not was-on) redacted-mode)
               (setq my/redacted--previous-display-table saved))
              ((and was-on (not redacted-mode))
               (setq buffer-display-table my/redacted--previous-display-table
                     my/redacted--previous-display-table nil))
              ((and (not was-on) (not redacted-mode))
               (setq buffer-display-table saved))))))
  (advice-add 'redacted-mode :around #'my/redacted--toggle))

(map! :leader
      :desc "Redacted view" "t x" #'redacted-mode)

;; --- Org packages ------------------------------------------------------------

(use-package! org-habit
  :after org
  :config
  (setq org-habit-following-days 1
        org-habit-preceding-days 3
        org-habit-show-habits t))

(use-package! org-modern
  :hook (org-mode . global-org-modern-mode)
  :custom
  (org-modern-keyword nil)
  (org-modern-priority nil)  ; let our custom priority faces apply
  (org-modern-tag t))        ; keep tag rendering, use theme's face
(with-eval-after-load 'org (global-org-modern-mode))

;;; ============================================================================
;;; PROJECT MANAGEMENT
;;; ============================================================================

(after! projectile
  (add-to-list 'projectile-ignored-projects "~/")
  (add-to-list 'projectile-ignored-projects (expand-file-name "~")))

;;; ============================================================================
;;; AI / LLM
;;; ============================================================================

;; Shared API key for OpenCode Zen/Go (https://opencode.ai/docs/zen/):
;; OPENCODE_API_KEY env var first, then the credential the opencode CLI itself
;; uses (~/.local/share/opencode/auth.json), then the legacy credential store
;; (~/.config/opencode/service.json, "password" field).
(defun my/gptel-opencode-api-key ()
  "Return the OpenCode Zen/Go API key for gptel requests."
  (require (quote json))
  (let ((env-key (getenv "OPENCODE_API_KEY")))
    (or (and env-key (not (string-empty-p env-key)) env-key)
        (when-let* ((file (expand-file-name "~/.local/share/opencode/auth.json"))
                    (json (ignore-errors (json-read-file file)))
                    (entry (or (map-elt json 'opencode-go)
                               (map-elt json "opencode-go")))
                    (key (or (map-elt entry 'key)
                             (map-elt entry "key"))))
          (and key (not (string-empty-p key)) key))
        (when-let* ((file (expand-file-name "~/.config/opencode/service.json"))
                    (json (ignore-errors (json-read-file file))))
          (or (map-elt json 'password)
              (map-elt json "password"))))))

;; gptel talks to remote LLM APIs; not part of the journaling setup, and the
;; package is not declared in packages.el on Termux.
(unless my/termux-p
  (use-package! gptel
    :config
    (when-let (env-key (getenv "OPENAI_API_KEY"))
      (setopt gptel-api-key env-key))
    ;; Only OpenCode Go and OpenCode Zen are registered here, and only their
    ;; OpenAI-compatible chat/completions models. Models served over the
    ;; Responses API (Grok, GPT, Muse Spark) or the Anthropic /messages API
    ;; (Claude, Gemini, some Qwen/MiniMax) cannot be used by gptel's OpenAI
    ;; backend and are not registered, so they do not show in the gptel menu.
    ;; OpenCode Go subscription (https://opencode.ai/docs/go/).
    (defvar my/gptel-go-backend nil
      "The gptel backend for the OpenCode Go subscription.")
    (setq my/gptel-go-backend
          (gptel-make-openai "OpenCode Go"
            :host "opencode.ai"
            :endpoint "/zen/go/v1/chat/completions"
            :stream t
            :key #'my/gptel-opencode-api-key
            :models '(glm-5.3-flash glm-5.3 glm-5.2
                      kimi-k3 kimi-k2.7-code kimi-k2.6
                      longcat-2.0 longcat-2.5-preview-free
                      deepseek-v4.1-flash deepseek-v4-pro deepseek-v4-flash
                      deepseek-v4-flash-vision-exp
                      mimo-v2.6-flash mimo-v2.6-pro
                      mimo-v2.5 mimo-v2.5-pro
                      hy4-preview hy3
                      space-bunny-free)))
    ;; OpenCode Zen - pay-per-use gateway (https://opencode.ai/docs/zen/),
    ;; same key as Go. Paid models bill against the Zen balance (requests fail
    ;; with a 401 auth error until credits are added); the free models
    ;; (deepseek-v4-flash-free, mimo-v2.5-free, ...) are free but their data may
    ;; be used for model training. Deprecated Zen models are not registered.
    (gptel-make-openai "Zen"
      :host "opencode.ai"
      :endpoint "/zen/v1/chat/completions"
      :stream t
      :key #'my/gptel-opencode-api-key
      :models '(deepseek-v4.1-flash deepseek-v4-pro deepseek-v4-flash
                deepseek-v4-flash-vision-exp deepseek-v4-flash-free
                minimax-m3 minimax-m2.7
                glm-5.3-flash glm-5.3 glm-5.2 glm-5.1
                kimi-k3 kimi-k2.7-code kimi-k2.6
                qwen3.8-max
                big-pickle
                mimo-v2.6-flash-free mimo-v2.5-free
                space-bunny-free longcat-2.5-preview-free
                ling-3.0-flash-fin-free nemotron-3-ultra-free
                nemotron-3.5-lightning-free))
    (setq gptel-backend my/gptel-go-backend
          gptel-model 'deepseek-v4.1-flash)))

;; Doom's `spell +flyspell' module binds [return] in `flyspell-mouse-map', the
;; overlay keymap that is active on misspelled words.  Any binding for [return]
;; there suppresses Emacs' default [return] -> RET translation, so RET-based
;; transient menus such as `gptel-menu' report "Unbound suffix" for the Return
;; key while point is on a misspelled word.  Remove that binding.  Do not
;; "fix" it by rebinding [return] to `flyspell-correct-at-point': any binding
;; for [return] keeps the translation suppressed.  The RET binding in the same
;; map still corrects the word at point.
(after! flyspell
  (define-key flyspell-mouse-map [return] nil))
;;(setq doom-emoji-font (font-spec :family "Segoe UI Emoji"))

;;;;
;;;; Kasane teto ASCII braile banner 
;;;;

(defun my-weebery-is-always-greater ()
  (let* ((banner '("⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⠎⡼⢹⠃⠀⠀⠀⠀⠀⠀⣀⣠⡴⠾⠛⠛⠒⠈⠉⠑⠒⠒⠭⣿⠀⠀⠀⠀⠙⢄⠀⠀⠀⠀⠀⢸⠀⠀⢀⣀⣀⠀⠀⣀⣀⣀⣀⠀⠀⠀"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⡜⣸⠁⣾⠀⠀⢀⣠⡴⠚⠉⠈⠁⠀⠀⠀⠀⣀⣠⣤⣤⣀⡀⠀⠈⣇⠀⠐⠮⢢⡈⢦⡀⠀⠀⢀⣾⠾⠽⠓⠒⠒⠀⠀⠐⠒⠒⠚⢯⠹⡆"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⢰⠃⣏⠀⡏⣠⢔⡽⠋⠀⠀⠀⠀⠀⠀⠀⠐⠉⠀⠀⠀⠀⠀⠉⠙⠲⣜⢦⣀⡀⠀⠑⡞⢹⠀⣠⠞⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⡼⠞⣻"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠘⢦⣘⢦⡺⡵⠋⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠳⣄⠈⠉⠑⢷⣻⡉⠁⠀⠀⠀⠀⠀⠀⢀⣀⡠⠴⢒⣋⣁⣀⢤⡇"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣨⢛⣿⠿⠆⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣠⠏⣳⡀⠀⠀⢣⢧⠀⠀⠀⠀⠀⠀⠈⠉⠉⠉⢁⣀⣀⣀⣼⣸⠀"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⢰⢣⠞⠁⠀⠀⠀⢤⠀⠀⠀⠀⠀⠀⠀⠐⡄⠀⠀⠀⠀⠀⠀⢀⣤⣺⠵⠚⠁⠹⣄⠀⠈⣿⠀⣀⣀⣤⣤⡤⠀⠀⠀⠋⠉⠛⠳⣶⢤⡄⠀"
                   "⠀⠀⠀⣀⡠⠤⠔⠒⠚⣿⠋⠀⠀⠀⠀⠀⢸⡀⠀⠀⠀⠀⠀⠀⠀⢹⡀⠀⣀⣤⡄⣠⠞⠁⠀⠀⠀⠀⠱⣜⣆⠀⢹⢫⠟⠋⠉⠀⠀⠀⠀⢀⣀⡠⠤⠔⠓⢻⠄⠀"
                   "⠤⠒⠉⠁⠀⠀⠀⠀⠐⡏⠀⠀⠀⠀⠀⠀⠀⣇⠀⠀⠀⠀⠀⣀⣠⠤⣷⣯⢟⡽⠋⠁⠀⠀⠀⠀⠀⠀⠀⠈⢿⣧⠘⡏⡇⠀⠀⠀⠀⠀⠀⠉⠛⠒⠒⠒⠲⡞⡆⠀"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⡷⣄⢀⣀⣀⣀⣀⣀⣿⡤⠴⠒⠚⣉⡥⠔⠊⠹⡌⠻⢄⡀⠀⢤⣀⠀⠀⠀⠀⠀⠀⠀⠳⡀⡇⢧⠀⠀⠀⠀⠀⠀⠀⠀⠀⣀⣀⣀⣸⡇⠀"
                   "⠀⠀⠀⠀⠀⣀⡄⠀⠀⣇⣄⣀⣀⣀⣀⣠⡴⣾⠻⡖⠒⠋⠁⠀⠀⠀⠀⢹⡉⢀⣿⣷⣦⣬⣝⣻⣖⡶⠦⠤⠴⢶⣿⡇⠸⢖⣲⠶⠆⠀⠀⠀⠀⠀⠙⠫⢕⣦⡁⠀"
                   "⠀⠀⣠⠔⠊⠁⠀⠀⠀⡇⠀⠀⠀⠀⠀⠀⠀⡞⠀⠜⢦⡠⣀⠀⠀⠀⠀⠈⢣⠸⡟⣿⢀⣤⡟⠻⡿⡇⠀⠀⠀⣏⡜⡇⠀⢸⡆⠀⠀⠀⠀⠀⠀⠀⢀⣀⣠⠷⠇⠀"
                   "⣰⣿⠓⠀⠀⠀⠀⠀⠀⣇⠀⢲⠀⠀⠀⠀⣰⢧⣷⣾⣿⣿⣾⢷⣦⢤⣀⣀⣈⣧⠀⠸⣌⣻⡧⣤⡷⣷⠀⠀⠀⣟⠀⡇⠀⠘⡇⠀⠀⠀⠀⠀⠀⠀⠈⠉⠉⣏⡳⠀"
                   "⡏⢧⠀⠀⠀⠀⠀⠀⠀⢸⠀⢸⠀⠀⠀⢠⣿⣿⠟⢹⠀⣾⡞⣇⠀⠀⠀⠀⠀⠀⠀⠀⠙⠛⠛⠉⠀⡟⠀⠀⢠⡏⢠⠃⠀⠀⢷⡠⣤⣀⡀⠀⠀⢀⣠⡤⠤⣽⠀⠀"
                   "⢱⠈⢆⠀⠀⠀⠀⠀⠀⢸⠀⡞⠀⠀⢀⠞⢿⢿⣄⠸⣄⠽⢵⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣽⠀⠀⣼⡠⠃⠀⠀⠀⠀⡞⠉⠁⠀⠀⠀⠀⠀⠹⣽⠀⠀⠀"
                   "⠀⢧⠘⡄⣀⣤⣴⡶⠆⣿⣼⠁⢀⡴⠋⠀⠈⢧⠉⠓⠈⠛⠛⠁⠀⠀⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠿⢹⠀⢠⡿⠁⠀⠀⠀⠀⠀⡇⠀⠀⠀⠀⠀⠀⠀⠶⣟⡀⠀⠀"
                   "⠀⢸⡰⡫⣷⠟⠁⠀⠀⠟⢻⠴⠋⢻⡀⠀⠀⠈⣧⠀⠀⠀⠀⠀⠀⠀⠈⠑⠀⠀⠀⠀⡀⠀⠀⠀⠀⢸⠀⢸⠹⡀⠀⠀⠀⠀⠀⠛⠒⠦⠤⢤⣀⠀⠀⢀⡴⠃⠀⠀"
                   "⠀⠀⠘⡔⣇⠀⠀⠀⠀⠀⠀⠀⢛⠯⣷⡀⠀⠀⢹⣆⠀⠀⠀⠀⠀⠀⠀⣀⢀⣀⠤⠚⠁⠀⠀⠀⠀⢸⣀⡏⠀⠱⡄⠀⠀⠀⠀⠀⠀⠀⠀⣠⣞⠥⠖⠚⠁⠀⠀⠀"
                   "⠀⠀⠀⠘⡞⡆⠀⣀⠀⠀⠀⠀⠈⣆⣸⡳⣄⠀⠀⢟⠦⡀⠀⠀⠀⠀⠀⠉⠉⠀⠀⠀⠀⠀⠀⠀⡰⢻⡾⠑⠦⣄⣙⢦⡀⠀⠀⠀⠀⢀⡾⠋⠀⠀⠀⠀⠀⠀⠀⠀"
                   "⠀⠀⠀⠀⢹⠷⣪⠋⠀⠀⠀⠀⠀⠁⢠⠃⠈⠣⡀⠘⡆⠈⠓⢤⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣠⠞⠁⠈⣇⡀⠀⠀⠈⠉⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀"
                   "⠀⠀⠀⠀⠀⠀⢳⠀⠀⠀⠀⣀⡤⠤⠞⠃⠀⠀⠈⠳⢼⣄⠀⠀⠀⠉⢓⣲⡤⠤⣄⣀⡴⠊⠀⠀⠀⣀⡽⠋⣧⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀"
                   "⠀⠀⠀⠀⠀⠀⠈⣧⡠⠤⠤⠭⠭⠶⣤⡀⠀⠀⠀⠀⠀⠈⠁⠀⠀⠀⡿⣝⣓⣒⡒⠒⢖⠲⣖⣚⣩⠥⠖⠋⢸⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⡇⠀⠀⠀⠉⠉⢹⡀⡇⢠⢤⣴⣶⣷⠈⡆⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣠⡾⠛⠉⠉⠛⠓⠶⣾⣿⣹⣭⣿⣧⣀⡀⠀⠀⠀⠀⡇⣇⠘⠛⠛⠋⣁⡠⣿⡲⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀" ;
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⡼⠋⠀⠀⠀⠀⠀⠀⠀⣸⠁⠸⣿⣷⠀⠀⠉⠙⠓⠒⠒⠳⣟⠶⣖⠋⠉⢀⣴⣿⠿⢭⣷⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀"
                   "⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣰⠟⠁⠀⠀⠀⠀⠀⠀⠀⢠⠇⠀⠀⢻⣿⡄⠀⠀⠀⠀⠀⣀⣴⣿⣷⣮⣙⣶⣿⠟⠁⠀⠀⢸⠈⠛⡶⠤⣀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀"))
         (longest-line (apply #'max (mapcar #'length banner))))
    (propertize
     (mapconcat (lambda (line)
                  (concat line (make-string (max 0 (- longest-line (length line))) 64)))
                banner "\n")
     'face '+dashboard-banner
     'line-height 0.8)))

(setq +dashboard-ascii-banner-fn #'my-weebery-is-always-greater) 

(add-hook '+dashboard-mode-hook
          (lambda ()
            (setq line-spacing 0)))

(setq unicode-fonts-generated-fontset-cache nil unicode-fonts-block-font-mapping nil)

(defun on-after-init ()
  (unless (display-graphic-p (selected-frame))
    (set-face-background 'default "unspecified-bg" (selected-frame))))
(add-hook 'window-setup-hook #'on-after-init)


;; [[https://stackoverflow.com/questions/19054228/emacs-disable-theme-background-color-in-terminal/33298750#33298750][Emacs: disable theme background color in terminal - Stack Overflow]]
(defun on-frame-open (&optional frame)
  "If the FRAME created in terminal don't load background color."
  (unless (display-graphic-p frame)
    (set-face-background 'default "unspecified-bg" frame)))
(add-hook 'after-make-frame-functions #'on-frame-open)

;; bun's global bin dir holds pi-acp, pi, and opencode2 — make sure it is on
;; exec-path even when DOOM was launched without the full login PATH.
(add-to-list 'exec-path (expand-file-name "~/.bun/bin"))

;; --- agent-shell + agent ACP integrations (pi / opencode / opencode2) ---
;; agent-shell drives external ACP agents (pi-acp, opencode, opencode2) that
;; are not installed on Termux, and the acp / agent-shell packages are not
;; declared there.  Skip the whole integration.
(unless my/termux-p
  (require 'acp)
  (require 'agent-shell)
  (require 'agent-shell-pi)
  (require 'agent-shell-opencode)

  ;; pi — via the pi-acp ACP adapter (spawns `pi --mode rpc'). Install with:
  ;;   bun add -g pi-acp
  (setq agent-shell-pi-acp-command '("pi-acp"))

  ;; opencode (classic, /usr/sbin/opencode) — built-in ACP server.
  (setq agent-shell-opencode-acp-command '("opencode" "acp"))

  ;; opencode2 (beta, ~/.bun/bin/opencode2) — built-in ACP server.
  ;; A distinct config so it can coexist with `opencode'.
  (defun my/agent-shell-opencode2-make-agent-config ()
    "Create an OpenCode2 (beta) agent configuration for agent-shell."
    (agent-shell-make-agent-config
     :identifier 'opencode2
     :mode-line-name "OpenCode2"
     :buffer-name "OpenCode2"
     :shell-prompt "OpenCode2> "
     :shell-prompt-regexp "OpenCode2> "
     :welcome-function #'agent-shell-opencode--welcome-message
     :icon-name "opencode.png"
     :client-maker (lambda (buffer)
                     (agent-shell--make-acp-client
                      :command "opencode2"
                      :command-params '("acp")
                      :environment-variables nil
                      :context-buffer buffer))
     :install-instructions "Install opencode2 with: bun add -g @opencode-ai/cli"))

  ;;;###autoload
  (defun my/agent-shell-opencode2-start-agent ()
    "Start an interactive OpenCode2 agent shell."
    (interactive)
    (agent-shell--dwim :config (my/agent-shell-opencode2-make-agent-config)
                       :new-shell t))

  ;; Restrict the agent picker to this repo's three integrated agents.
  (setq agent-shell-agent-configs
        (list #'agent-shell-pi-make-agent-config
              #'agent-shell-opencode-make-agent-config
              #'my/agent-shell-opencode2-make-agent-config))

  ;; Default to pi, but keep the picker so opencode / opencode2 can be
  ;; chosen per shell.  For an unconditional pi default use `'pi' instead.
  (setq agent-shell-preferred-agent-config '(preselect . pi))

  ;; --- agent-shell evil-mode tweaks (from agent-shell README) ---
  (evil-define-key 'insert agent-shell-mode-map (kbd "RET") #'newline)
  (evil-define-key 'normal agent-shell-mode-map (kbd "RET") #'comint-send-input)
  (add-hook 'diff-mode-hook
            (lambda ()
              (when (string-match-p "\\*agent-shell-diff\\*" (buffer-name))
                (evil-emacs-state))))

  ;; --- agent-shell: ACP elicitation support (pi ask_user freeform answers) ---
  ;; pi-acp asks freeform questions via ACP `elicitation/create'
  ;; (UNSTABLE protocol feature). Upstream agent-shell does not handle it yet,
  ;; so bridge it here: prompt in the minibuffer, respond accept/decline/cancel.
  (defun my/agent-shell--prompt-elicitation-property (name prop-schema &optional context)
    "Prompt for elicitation property NAME using PROP-SCHEMA.
When CONTEXT is non-nil, prepend it to the prompt."
    (let* ((type (map-elt prop-schema 'type))
           (base (or (map-elt prop-schema 'title) (symbol-name name)))
           (prompt (format "%s%s: " (if context (concat context " — ") "") base))
           (enum (map-elt prop-schema 'enum))
           (default (map-elt prop-schema 'default)))
      (cond
       (enum (completing-read prompt enum nil nil nil nil default))
       ((equal type "boolean") (yes-or-no-p prompt))
       ((member type '("number" "integer")) (read-number prompt default))
       ((equal type "array") (read-string prompt (when (and default (listp default))
                                                   (string-join default ","))))
       (t (read-string prompt default)))))

  (defun my/agent-shell--handle-elicitation (acp-request state)
    "Handle ACP ELICITATION-REQUEST with STATE via minibuffer prompts."
    (let* ((params (map-elt acp-request 'params))
           (mode (map-elt params 'mode))
           (message (map-elt params 'message))
           (schema (map-elt params 'requestedSchema))
           (client (map-elt state :client))
           (request-id (map-elt acp-request 'id))
           (respond (lambda (result)
                      (acp-send-response
                       :client client
                       :response (list (cons :request-id request-id)
                                       (cons :result result))))))
      (condition-case err
          (if (not (equal mode "form"))
              (funcall respond (list (cons 'action "decline")))
            (let* ((properties (map-elt schema 'properties))
                   (first (car properties))
                   (content
                    (mapcar (lambda (prop-entry)
                              (cons (car prop-entry)
                                    (my/agent-shell--prompt-elicitation-property
                                     (car prop-entry) (cdr prop-entry)
                                     (and (eq prop-entry first) message))))
                            properties)))
              (funcall respond (list (cons 'action "accept")
                                     (cons 'content content)))))
        (quit
         (funcall respond (list (cons 'action "cancel")))))))

  (defun my/agent-shell--on-request-around (orig-fn &rest args)
    "Handle `elicitation/create' requests in ARGS; otherwise call ORIG-FN."
    (let ((acp-request (plist-get args :acp-request)))
      (if (equal (map-elt acp-request 'method) "elicitation/create")
          (my/agent-shell--handle-elicitation acp-request (plist-get args :state))
        (apply orig-fn args))))

  (advice-add 'agent-shell--on-request :around #'my/agent-shell--on-request-around))

;;; ============================================================================
;;; LSP / SCALA
;;; ============================================================================

;; --- Scala: eglot + Metals + corfu ------------------------------------------
;; `:tools (lsp +eglot)' means Doom's `:lang scala +lsp' does NOT install
;; lsp-metals (see modules/lang/scala/packages.el); eglot talks to the `metals'
;; server directly, which is already in its default `eglot-server-programs'.
;; Keep a single completion backend: corfu + cape, no company, no lsp-mode.

;; Metals returns `jar:file:...' URIs for symbols defined in dependencies.
;; Without jarchive, Emacs has no file-name-handler for them and M-. cannot open
;; the source.  See https://scalameta.org/metals/docs/editors/emacs/#eglot
;; Language-server setup (eglot + Metals + Scala) has no meaning on the phone:
;; no LSP, no JVM, no scala-mode.  The desktop path is unchanged.
(unless my/termux-p
  (after! eglot
    (require 'jarchive nil t)
    (when (fboundp 'jarchive-mode)
      (jarchive-mode 1)))

  ;; Make Corfu pop up on the characters Metals uses as completion triggers
  ;; (member access and string interpolators).  `corfu-auto-trigger' is a global
  ;; variable, so set it buffer-locally to keep `{` from opening the popup in
  ;; other major modes.  See the same Metals page, "Automatic completion inside
  ;; string interpolators".
  (after! scala-mode
    (add-hook 'scala-mode-hook
              (lambda () (setq-local corfu-auto-trigger ".${"))))

  ;;; --- Java: eglot + JDTLS -------------------------------------------------
  ;; Doom's `:lang java +lsp' only wires up an auto-start hook in lsp-mode
  ;; mode (lang/java/+lsp.el is guarded to `:tools lsp -eglot').  Under
  ;; eglot we have to register the jdtls command and hook `lsp!' ourselves.
  ;; jdtls's default `-data' is derived from the basename of the cwd, which
  ;; collides between projects sharing a directory name, so pin a per-project
  ;; data directory here.
  (after! eglot
    (defun my/jdtls--command (&optional _interactive project)
      "Return a jdtls contact list with a project-unique `-data' dir."
      (let* ((root (if (and project (fboundp 'project-root))
                       (ignore-errors (project-root project))
                     default-directory))
             (data (expand-file-name
                    (concat "jdtls-" (md5 (or root default-directory)))
                    (expand-file-name "~/.cache/jdtls"))))
        (make-directory (file-name-directory data) t)
        (list "jdtls" "-data" data)))
    (setf (alist-get '(java-mode java-ts-mode) eglot-server-programs
                     nil nil #'equal)
          #'my/jdtls--command))

  (add-hook 'java-mode-local-vars-hook #'lsp! 'append)
  (add-hook 'java-ts-mode-local-vars-hook #'lsp! 'append)

  ;; Metals runs in its own JVM.  The Arch launcher's defaults omit GC tuning, so
  ;; supply Metals' recommended options (G1GC + string dedup) while keeping its 25%
  ;; RAM cap.  `setenv' updates `process-environment', which the process eglot
  ;; spawns inherits.  Takes effect the next time a Metals server starts.
  (setenv "METALS_JAVA_OPTS"
          (mapconcat #'identity
                     '("-XX:+UseG1GC"
                       "-XX:+UseStringDeduplication"
                       "-Xss4m"
                       "-Xms100m"
                       "-XX:MaxRAMPercentage=25.0")
                     " ")))

;;; ============================================================================
;;; LEETCODE
;;; ============================================================================

;; The LeetCode package talks to an external judge and needs network + a login;
;; it is not part of the journaling setup.
(unless my/termux-p
  (use-package! leetcode
    :config
    (setq leetcode-prefer-language "rust")
    (setq leetcode-prefer-sql "mysql")
    (setq leetcode-save-solutions t)
    (setq leetcode-directory "~/Projects/lc-solves")))

;;; ============================================================================
;;; TERMINAL GRAPHICS (kitty-graphics) & GHOSTTY TERMINAL EMULATOR (ghostel)
;;; ============================================================================

;; kitty-graphics.el — images, video (mpv), PDFs (doc-view) and org LaTeX/typst
;; previews rendered inside terminal Emacs (emacs -nw) via the Kitty graphics
;; protocol (kitty, Ghostty, WezTerm) or Sixel (foot, Konsole, tmux >= 3.4).
;; `kitty-graphics-setup' is daemon- and tty-aware: under --daemon it defers
;; enabling to the first `emacsclient -t' frame and detects every later client,
;; so calling it unconditionally is safe.  In org: C-c C-x C-v toggles inline
;; images, C-c C-x C-l previews LaTeX fragments.
;; The package is not declared in packages.el on Termux (see the note there),
;; and Termux's terminal speaks neither the Kitty graphics protocol nor Sixel.
(unless my/termux-p
  (use-package! kitty-graphics
    :config
    (when (executable-find "mpv")
      (setq kitty-graphics-enable-video t)) ; inline video playback (mpv 0.36+)
    (kitty-graphics-setup)))

;; ghostel — terminal emulator powered by libghostty-vt, the VT engine behind
;; Ghostty.  True color, Kitty keyboard/graphics protocols, hyperlinks, shell
;; integration (bash/zsh/fish/nushell) out of the box.  Input modes: semi-char
;; (default, C-c C-j to toggle), char (C-c M-d), line (C-c C-l), emacs
;; (C-c C-e), copy (C-c C-t).
;;
;; The `:term ghostel' module (init.el) brings the packages, the evil-ghostel
;; hook, popup rules, and the vterm-compatible leader keys: `SPC o t' toggles
;; a project-root ghostel popup, `SPC o T' opens a terminal in the current
;; window.
;; Not available on Termux: the `:term ghostel' module is dropped there (see
;; init.el), so the commands would be void.
(unless my/termux-p
  (map! :leader
        :desc "Ghostel terminal"         "o g" #'ghostel
        :desc "Ghostel project terminal" "o G" #'ghostel-project))

;;; ============================================================================
;;; KITTY KEYBOARD PROTOCOL (kkp) — daemon workaround
;;; ============================================================================

;; Doom's `:os tty' module enables kkp, but with Emacs running as a daemon
;; (`emacs --fg-daemon') kkp's setup cannot complete for `emacsclient -t' frames:
;; its query/reply handshake is asynchronous, and while the frame is still being
;; initialized the terminal's answer is consumed as ordinary input.  kkp then
;; reads only the tail of the reply (e.g. "62;"), fails its match test, and leaves
;; its "setup already in progress" flag set, which blocks every later retry.
;;
;; The visible result: kitty is left in the extended key mode (ESC arrives as
;; "CSI 27 u") while no keymap decodes it, so ESC shows up as "M-[ 27 u" instead
;; of leaving insert state.
;;
;; Work around it by asking the terminal directly (the same synchronous query
;; `M-x kkp-status' uses) once the frame exists, then doing what kkp does after a
;; successful reply: push the flags, record the terminal's answer, and install the
;; decode maps.  Mirrors upstream's unmerged fix for kkp issue #17 (b42a470).
;;
;; Verify in a tty client frame with `M-x kkp-status': it must say "KKP active in
;; this terminal", and ESC must leave insert state on the first press.
;;
;; This is version-specific by nature -- drop it once kkp handles daemons itself.
;; The kitty keyboard protocol workaround below exists for kitty and Ghostty
;; terminals reached through emacsclient -t frames.  Termux talks to an
;; ordinary Android terminal, so skip it there.
(unless my/termux-p
  (declare-function kkp-setup-function-keys "kkp" (terminal))
  (declare-function kkp--calculate-flags-integer "kkp" nil)
  (declare-function kkp--csi-escape "kkp" (&rest args))
  (declare-function kkp--make-state "kkp" (&rest args))
  (declare-function kkp--process-keys "kkp" (prefix))
  (declare-function kkp--query-terminal-sync "kkp" (query &optional terminator))
  (declare-function kkp--reply-flags "kkp" (reply))
  (declare-function kkp--reply-indicates-support-p "kkp" (reply))
  (declare-function kkp--terminal-teardown "kkp" (terminal))

  (defun +kkp-setup-on-client-frame (frame)
    "Schedule the kkp setup for a new tty client frame."
    (when (and (not (display-graphic-p frame))
               (not (frame-parameter frame 'parent-frame))
               (require 'kkp nil t))
      (run-with-timer 1.0 nil #'+kkp-setup-terminal frame)))

  ;; In a daemon, suppress kkp's own asynchronous attempt: it cannot read the
  ;; terminal's reply while the client frame is initializing, so it fails its match
  ;; test, leaves "setup already in progress" set, and can let the reply leak into a
  ;; buffer as keys (upstream issues #21/#32).  Non-daemon tty sessions keep the
  ;; stock path, which works there.
  (defun +kkp-skip-async-in-daemon (fn &rest args)
    "Call FN with ARGS, except inside a daemon (see the synchronous path below)."
    (unless (daemonp)
      (apply fn args)))

  (advice-add 'kkp-enable-in-terminal :around #'+kkp-skip-async-in-daemon)

  (defun +kkp-setup-terminal (frame)
    "Set up the kitty keyboard protocol for FRAME's terminal, synchronously."
    (when (and (frame-live-p frame) (not (display-graphic-p frame)))
      (with-selected-frame frame
        (let* ((terminal (frame-terminal frame))
               (reply (condition-case nil
                          (kkp--query-terminal-sync "?u" ?u)
                        (error nil))))
          (when (and reply (kkp--reply-indicates-support-p reply))
            (kkp--terminal-teardown terminal)
            (set-terminal-parameter terminal 'kkp--state (kkp--make-state))
            (+kkp-enable-terminal terminal))))))

  (defun +kkp-enable-terminal (terminal)
    "Push the protocol flags to TERMINAL and install kkp's decode maps."
    (let ((wanted (kkp--calculate-flags-integer)))
      (when (and (integerp wanted) (> wanted 0))
        (send-string-to-terminal (format "\e[>%su" wanted) terminal)
        (when (fboundp 'kkp--flush-standard-output)
          (kkp--flush-standard-output))
        (let* ((reply (condition-case nil
                          (kkp--query-terminal-sync "?u" ?u)
                        (error nil)))
               (active (or (and reply (kkp--reply-flags reply)) wanted)))
          ;; Record the terminal as active via a fresh state: the accessor setters do
          ;; not exist when this file is evaluated before kkp is loaded, but the
          ;; constructor does.  (The decoder does not consult it, so a failure here
          ;; costs nothing but teardown bookkeeping.)
          (condition-case nil
              (set-terminal-parameter terminal 'kkp--state
                                      (kkp--make-state :enhancements active))
            (error nil))
          (kkp-setup-function-keys terminal)
          (dolist (target (frames-on-display-list terminal))
            (with-selected-frame target
              (normal-erase-is-backspace-mode 1)
              (dolist (prefix kkp--key-prefixes)
                (define-key input-decode-map (kkp--csi-escape (string prefix))
                            (lambda (_prompt) (kkp--process-keys prefix))))
              (run-hooks 'kkp-terminal-setup-complete-hook)))
          active))))

  (add-hook 'after-make-frame-functions #'+kkp-setup-on-client-frame))

;;; init.el --- kmacs: kayden's Emacs -*- lexical-binding: t -*-
;;
;; Fresh config (2026-12-08) for emacs-plus 31 with the frame-transparency patch.
;; Lives in ~/dotfiles/emacs (stowed to ~/.config/emacs).
;;
;; HOW TO FIND YOUR WAY AROUND
;;   SPC          leader: wait a moment and a popup lists every key (which-key)
;;   C-k          list of all MY keys (this file), searchable
;;   C-h k <key>  "what does this key do?"     C-h f / C-h v  describe function/variable
;;   SPC u r      reload this file after editing it
;;
;; Sections:  1 packages · 2 basics · 3 look · 4 vim (evil) · 5 completion
;;            6 files & projects · 7 code (Go, LSP, debug) · 8 git · 9 terminal
;;            10 Claude · 11 run · 12 keys (ked + nvim, 1:1)

;; ═════════════════════════════════════════════════════════════════════
;;  1. Packages
;; ═════════════════════════════════════════════════════════════════════
(require 'package)
(setq package-archives '(("gnu"    . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")
                         ("melpa"  . "https://melpa.org/packages/"))
      package-archive-priorities '(("gnu" . 3) ("nongnu" . 2) ("melpa" . 1)))
(package-initialize)
(unless package-archive-contents (package-refresh-contents))

(require 'use-package)
(setq use-package-always-ensure t
      use-package-expand-minimally t)

(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file 'noerror 'nomessage)
(add-to-list 'load-path (locate-user-emacs-file "lisp"))
(add-to-list 'custom-theme-load-path (locate-user-emacs-file "lisp"))

;; Go tools (gopls, dlv) live in ~/go/bin.
(dolist (dir (list (expand-file-name "~/go/bin") "/opt/homebrew/bin"))
  (add-to-list 'exec-path dir)
  (setenv "PATH" (concat dir ":" (getenv "PATH"))))

;; ═════════════════════════════════════════════════════════════════════
;;  2. Basics
;; ═════════════════════════════════════════════════════════════════════
(setq-default indent-tabs-mode nil
              tab-width 4
              fill-column 100
              truncate-lines t)
(setq make-backup-files nil
      auto-save-default nil
      create-lockfiles nil
      use-short-answers t
      ring-bell-function #'ignore
      confirm-kill-processes nil
      select-enable-clipboard t
      scroll-margin 3                  ; ked's scrolloff
      scroll-conservatively 101
      scroll-preserve-screen-position t
      mouse-wheel-progressive-speed nil
      display-line-numbers-type 'relative
      switch-to-prev-buffer-skip-regexp "\\`\\*" ; Tab/S-Tab skip *special* buffers
      recentf-max-saved-items 200
      mac-command-modifier 'super
      mac-option-modifier 'meta)

(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)
(global-auto-revert-mode 1)
(electric-pair-mode 1)
(delete-selection-mode 1)
(pixel-scroll-precision-mode 1)
(global-hl-line-mode 1)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)
(add-hook 'text-mode-hook #'display-line-numbers-mode)

;; ═════════════════════════════════════════════════════════════════════
;;  3. Look: dusk
;; ═════════════════════════════════════════════════════════════════════
(set-face-attribute 'default nil :family "JetBrainsMono Nerd Font Mono" :height 160)
(set-face-attribute 'fixed-pitch nil :family "JetBrainsMono Nerd Font Mono")
(set-face-attribute 'variable-pitch nil :family "SF Pro Text")
(load-theme 'dusk t)

;; Solid by default; SPC u g cycles to see-through levels.  Lower alpha = more wallpaper.
(defvar kayden-glass-levels '(1.0 0.8 0.62))
(defun kayden-glass-apply (&optional frame)
  "Give FRAME the dusk glass (blur needs emacs-plus's frame-transparency patch)."
  (with-selected-frame (or frame (selected-frame))
    (set-frame-parameter nil 'alpha-background (car kayden-glass-levels))
    (set-frame-parameter nil 'ns-background-blur 40)
    (set-frame-parameter nil 'ns-alpha-elements
                         '(ns-alpha-default ns-alpha-fringe ns-alpha-glyphs))))
(defun kayden-glass-cycle ()
  "Cycle how see-through the window is."
  (interactive)
  (setq kayden-glass-levels (append (cdr kayden-glass-levels) (list (car kayden-glass-levels))))
  (kayden-glass-apply)
  (message "glass: %d%% solid" (round (* 100 (car kayden-glass-levels)))))
(add-hook 'after-make-frame-functions #'kayden-glass-apply)
(add-hook 'emacs-startup-hook #'kayden-glass-apply) ; blur needs a nudge after the first redisplay

(use-package nerd-icons
  :custom (nerd-icons-font-family "JetBrainsMono Nerd Font Mono"))

(use-package doom-modeline
  :hook (after-init . doom-modeline-mode)
  :custom
  (doom-modeline-height 30)
  (doom-modeline-bar-width 4)
  (doom-modeline-buffer-file-name-style 'relative-to-project)
  (doom-modeline-modal-icon t)
  (doom-modeline-major-mode-icon t)
  (doom-modeline-buffer-encoding nil))

(use-package dashboard
  :custom
  (dashboard-banner-logo-title "dusk · kmacs")
  (dashboard-startup-banner (locate-user-emacs-file "banner.txt"))
  (dashboard-center-content t)
  (dashboard-vertically-center-content t)
  (dashboard-display-icons-p t)
  (dashboard-icon-type 'nerd-icons)
  (dashboard-set-heading-icons t)
  (dashboard-set-file-icons t)
  (dashboard-projects-backend 'project-el)
  (dashboard-items '((recents . 6) (projects . 5)))
  (dashboard-footer-messages '("SPC for everything · C-k for your keys · SPC a a talks to Claude"))
  :config
  (dashboard-setup-startup-hook))

(use-package rainbow-delimiters
  :hook (prog-mode . rainbow-delimiters-mode))

;; ═════════════════════════════════════════════════════════════════════
;;  4. Vim (evil)
;; ═════════════════════════════════════════════════════════════════════
(setq evil-want-keybinding nil
      evil-want-integration t
      evil-want-C-u-scroll t
      evil-want-C-d-scroll t
      evil-want-C-i-jump nil
      evil-want-Y-yank-to-eol t
      evil-undo-system 'undo-redo
      evil-split-window-below t
      evil-vsplit-window-right t
      evil-search-module 'evil-search
      evil-respect-visual-line-mode t)

(use-package evil
  :config
  (evil-mode 1)
  ;; :q closes the buffer, not Emacs (like ked and your nvim)
  (evil-ex-define-cmd "q"  #'kill-current-buffer)
  (evil-ex-define-cmd "q!" (lambda () (interactive) (set-buffer-modified-p nil) (kill-current-buffer)))
  (evil-ex-define-cmd "wq" (lambda () (interactive) (save-buffer) (kill-current-buffer)))
  (evil-ex-define-cmd "x"  (lambda () (interactive) (save-buffer) (kill-current-buffer)))
  (evil-ex-define-cmd "qa" #'save-buffers-kill-emacs)
  (setq evil-normal-state-cursor '(box "#b39df2")
        evil-insert-state-cursor '(bar "#b39df2")
        evil-visual-state-cursor '(box "#f4ae8a")))

(use-package evil-collection
  :after evil
  :config (evil-collection-init))

(use-package evil-commentary :after evil :config (evil-commentary-mode 1)) ; gc
(use-package evil-surround   :after evil :config (global-evil-surround-mode 1)) ; ys/cs/ds

(use-package which-key
  :ensure nil
  :custom (which-key-idle-delay 0.4) (which-key-separator " → ")
  :config (which-key-mode 1))

(use-package general
  :config (general-evil-setup))

;; ═════════════════════════════════════════════════════════════════════
;;  5. Completion: vertico (pickers) + corfu (as-you-type)
;; ═════════════════════════════════════════════════════════════════════
(use-package vertico
  :custom (vertico-count 12) (vertico-cycle t) (vertico-resize nil)
  :config (vertico-mode 1))
(use-package orderless
  :custom (completion-styles '(orderless basic))
          (completion-category-overrides '((file (styles basic partial-completion)))))
(use-package marginalia :config (marginalia-mode 1))
(use-package nerd-icons-completion
  :after marginalia
  :config (nerd-icons-completion-mode 1)
  :hook (marginalia-mode . nerd-icons-completion-marginalia-setup))
(use-package consult
  :custom (consult-narrow-key "<"))
(use-package embark :bind (("C-." . embark-act)))
(use-package embark-consult :after (embark consult))

(use-package corfu
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.15)
  (corfu-auto-prefix 1)
  (corfu-cycle t)
  (corfu-preselect 'prompt)
  (corfu-popupinfo-delay '(0.4 . 0.2))
  :bind (:map corfu-map
         ;; ked's completion menu keys
         ("C-n" . corfu-next)
         ("C-p" . corfu-previous)
         ("TAB" . corfu-insert) ("<tab>" . corfu-insert)
         ("RET" . corfu-insert)
         ("C-y" . corfu-insert)
         ("C-e" . corfu-quit))
  :config
  (global-corfu-mode 1)
  (corfu-popupinfo-mode 1)
  (corfu-history-mode 1))
(use-package nerd-icons-corfu
  :after corfu
  :config (add-to-list 'corfu-margin-formatters #'nerd-icons-corfu-formatter))
(use-package cape
  :init (add-hook 'completion-at-point-functions #'cape-file))

;; ═════════════════════════════════════════════════════════════════════
;;  6. Files & projects
;; ═════════════════════════════════════════════════════════════════════
(use-package treemacs
  :custom
  (treemacs-width 30)              ; ked filetree_width
  (treemacs-is-never-other-window t)
  (treemacs-no-png-images t)
  (treemacs-follow-after-init t)
  :config
  (treemacs-follow-mode 1)
  (treemacs-filewatch-mode 1)
  (treemacs-git-mode 'simple))
(use-package treemacs-evil :after (treemacs evil))
(use-package treemacs-nerd-icons
  :after treemacs
  :config (treemacs-load-theme "nerd-icons"))

(defun kayden-find-in (dir)
  "Fuzzy-find a file under DIR (like your nvim <leader>f* pickers)."
  (consult-fd (expand-file-name dir)))

;; ═════════════════════════════════════════════════════════════════════
;;  7. Code: tree-sitter, Go, LSP (eglot), diagnostics, debugger
;; ═════════════════════════════════════════════════════════════════════
;; Emacs 31 does this natively: use the tree-sitter mode for every language
;; that has one, and fetch + build a missing grammar the first time.
(setopt treesit-enabled-modes t
        treesit-auto-install-grammar 'always)

(setq go-ts-mode-indent-offset 4)
(add-to-list 'auto-mode-alist '("\\.go\\'" . go-ts-mode))
(add-to-list 'auto-mode-alist '("/go\\.mod\\'" . go-mod-ts-mode))

(use-package eglot
  :ensure nil
  :hook ((go-ts-mode python-ts-mode bash-ts-mode) . eglot-ensure)
  :custom
  (eglot-autoshutdown t)
  (eglot-events-buffer-config '(:size 0))
  (eglot-extend-to-xref t)
  :config
  (setq-default eglot-workspace-configuration
                '(:gopls (:staticcheck t
                          :usePlaceholders t
                          :hints (:assignVariableTypes t :compositeLiteralFields t
                                  :compositeLiteralTypes t :constantValues t
                                  :functionTypeParameters t :parameterNames t
                                  :rangeVariableTypes t)))))

(defun kayden-go-setup ()
  "Go buffers: real tabs shown 4 wide, gofmt + organize imports on save."
  (setq-local indent-tabs-mode t tab-width 4)
  (add-hook 'before-save-hook
            (lambda ()
              (when (eglot-managed-p)
                (ignore-errors
                  (eglot-code-actions nil nil "source.organizeImports" t))
                (eglot-format-buffer)))
            nil t))
(add-hook 'go-ts-mode-hook #'kayden-go-setup)

(use-package flymake
  :ensure nil
  :hook (prog-mode . flymake-mode)
  :custom (flymake-show-diagnostics-at-end-of-line 'short)) ; inline errors

(use-package eldoc-box ; K shows docs in a floating box
  :custom (eldoc-box-clear-with-C-g t))

(use-package dape ; debugger (Delve for Go)
  :custom
  (dape-buffer-window-arrangement 'right)
  (dape-inlay-hints t))

(use-package markdown-mode)
(use-package yaml-mode)

;; ═════════════════════════════════════════════════════════════════════
;;  8. Git
;; ═════════════════════════════════════════════════════════════════════
(use-package magit
  :custom (magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1))
(use-package diff-hl
  :hook ((prog-mode . diff-hl-mode) (text-mode . diff-hl-mode)
         (magit-post-refresh . diff-hl-magit-post-refresh))
  :config (diff-hl-flydiff-mode 1))

;; ═════════════════════════════════════════════════════════════════════
;;  9. Terminal (vterm, pops up at the bottom like toggleterm)
;; ═════════════════════════════════════════════════════════════════════
(use-package vterm
  :custom
  (vterm-always-compile-module t)
  (vterm-max-scrollback 10000)
  (vterm-shell (or (getenv "SHELL") "/bin/zsh")))

(add-to-list 'display-buffer-alist
             '("\\`\\*term\\*\\'"
               (display-buffer-in-side-window)
               (side . bottom) (window-height . 0.3) (slot . 0)))

(defun kayden-terminal-toggle ()
  "Show/hide the bottom terminal (ked's C-j, nvim's <leader>tt)."
  (interactive)
  (let ((win (get-buffer-window "*term*")))
    (if win
        (delete-window win)
      (let ((default-directory (or (and (project-current) (project-root (project-current)))
                                   default-directory)))
        (if (get-buffer "*term*")
            (pop-to-buffer "*term*")
          (let ((buf (save-window-excursion (vterm "*term*"))))
            (pop-to-buffer buf)))))))

;; ═════════════════════════════════════════════════════════════════════
;;  10. Claude (claude-code-ide: Claude Code inside Emacs, with diffs + LSP tools)
;; ═════════════════════════════════════════════════════════════════════
(use-package claude-code-ide
  :vc (:url "https://github.com/manzaltu/claude-code-ide.el" :rev :newest)
  :custom
  (claude-code-ide-terminal-backend 'vterm)
  (claude-code-ide-window-side 'right)
  (claude-code-ide-window-width 90)
  (claude-code-ide-show-backend-recommendation nil)
  :config
  (claude-code-ide-emacs-tools-setup)) ; lets Claude use xref/project/diagnostics

;; ═════════════════════════════════════════════════════════════════════
;;  11. Run (ked's C-e, nvim's <leader>r)
;; ═════════════════════════════════════════════════════════════════════
(setq compilation-scroll-output t
      compilation-ask-about-save nil)
(add-to-list 'display-buffer-alist
             '("\\`\\*compilation\\*\\'"
               (display-buffer-in-side-window)
               (side . bottom) (window-height . 0.3) (slot . 1)))

(defun kayden--compile-here (cmd &optional dir)
  (let ((default-directory (or dir default-directory)))
    (compile cmd)))

(defun kayden--project-root ()
  (if (project-current) (project-root (project-current)) default-directory))

(defun kayden-run-file ()
  "Save and run the current file."
  (interactive)
  (save-buffer)
  (let* ((f (shell-quote-argument (buffer-file-name)))
         (cmd (pcase major-mode
                ((or 'go-ts-mode 'go-mode) (concat "go run " f))
                ((or 'python-ts-mode 'python-mode) (concat "python3 " f))
                ((or 'sh-mode 'bash-ts-mode) (concat "bash " f))
                ('lua-mode (concat "lua " f)))))
    (if cmd (kayden--compile-here cmd) (message "No runner for %s" major-mode))))

(defun kayden-go-test-func ()
  "Run the Go test the cursor is in."
  (interactive)
  (let ((name (replace-regexp-in-string "\\`.*\\." "" (or (add-log-current-defun) ""))))
    (if (string-empty-p name)
        (message "Not inside a function")
      (kayden--compile-here (format "go test -v -run '^%s$' ." name)))))

(defun kayden-go (args &optional root)
  (save-some-buffers t)
  (kayden--compile-here (concat "go " args) (and root (kayden--project-root))))

(defun kayden-reload ()
  "Reload init.el."
  (interactive)
  (load-file user-init-file)
  (message "init.el reloaded"))

;; ═════════════════════════════════════════════════════════════════════
;;  12. Keys — 1:1 with ked and your nvim
;; ═════════════════════════════════════════════════════════════════════
;;  ked (ctrl)                        nvim (SPC leader)
;;  C-p  find files                   SPC f f find files     SPC f p ~/programs/projects
;;  C-e  run file                     SPC f d ~/dotfiles     SPC f w ~/Downloads
;;  C-s  save                         SPC f D ~/Documents    SPC f r recent  SPC f g grep
;;  C-k  help (all my keys)           SPC e   file tree      SPC t t terminal
;;  C-l  command (M-x)                SPC b c close buffer   SPC b p pick buffer
;;  C-t  theme picker                 SPC r   run file       SPC q q quit Emacs
;;  C-j  terminal                     SPC l g git (magit)    SPC u g glass level
;;  C-f  file tree                    SPC o a / SPC a a  start Claude
;;  Tab / S-Tab  next/prev buffer     SPC o t / SPC a t  show/hide Claude
;;  insert C-a  paste                 SPC o s / SPC a s  send selection to Claude
;;  C-\  terminal (toggleterm)        SPC a m Claude menu    SPC a p quick prompt
;;  completion: C-n/C-p move · Tab/Enter/C-y accept · C-e close · C-SPC open
;;
;;  Go: SPC g r run pkg · g t test pkg · g T test func · g a test all · g v vet · g m tidy
;;  Debug: SPC d d start · d b breakpoint · d n next · d s step in · d c continue · d q quit
;;  LSP: g d definition · K docs · g r references · ] d / [ d next/prev error
;;       SPC c a code action · SPC c r rename · SPC c f format · SPC c e all errors

;; ked's ctrl keys (normal + visual + insert where it makes sense)
(general-define-key
 :states '(normal visual motion)
 :keymaps 'override
 "C-p" (lambda () (interactive) (kayden-find-in (kayden--project-root)))
 "C-e" #'kayden-run-file
 "C-s" #'save-buffer
 "C-k" #'general-describe-keybindings
 "C-l" #'execute-extended-command
 "C-t" #'consult-theme
 "C-j" #'kayden-terminal-toggle
 "C-f" #'treemacs
 "C-\\" #'kayden-terminal-toggle)

(general-define-key
 :states 'normal
 "TAB" #'next-buffer "<tab>" #'next-buffer
 "S-TAB" #'previous-buffer "<backtab>" #'previous-buffer
 "K" #'eldoc-box-help-at-point
 "g r" #'xref-find-references
 "] d" #'flymake-goto-next-error
 "[ d" #'flymake-goto-prev-error)

(general-define-key
 :states 'insert
 "C-s" #'save-buffer
 "C-e" #'kayden-run-file
 "C-a" #'yank
 "C-SPC" #'completion-at-point)

(with-eval-after-load 'vterm
  (general-define-key :keymaps 'vterm-mode-map :states '(normal insert emacs)
                      "C-j" #'kayden-terminal-toggle "C-\\" #'kayden-terminal-toggle))

;; space leader
(general-create-definer leader
  :states '(normal visual motion)
  :keymaps 'override
  :prefix "SPC")

(leader
  "f"   '(:ignore t :which-key "find")
  "f f" '((lambda () (interactive) (kayden-find-in (kayden--project-root))) :which-key "files")
  "f p" '((lambda () (interactive) (kayden-find-in "~/programs/projects")) :which-key "projects")
  "f d" '((lambda () (interactive) (kayden-find-in "~/dotfiles")) :which-key "dotfiles")
  "f w" '((lambda () (interactive) (kayden-find-in "~/Downloads")) :which-key "downloads")
  "f D" '((lambda () (interactive) (kayden-find-in "~/Documents")) :which-key "documents")
  "f l" '((lambda () (interactive) (kayden-find-in "~/learn-go")) :which-key "learn-go")
  "f r" '(consult-recent-file :which-key "recent")
  "f g" '(consult-ripgrep :which-key "grep")
  "f s" '(consult-imenu :which-key "symbols")
  "f P" '(project-switch-project :which-key "switch project")
  "e"   '(treemacs :which-key "file tree")
  "t"   '(:ignore t :which-key "terminal")
  "t t" '(kayden-terminal-toggle :which-key "terminal")
  "b"   '(:ignore t :which-key "buffer")
  "b c" '(kill-current-buffer :which-key "close")
  "b p" '(consult-buffer :which-key "pick")
  "r"   '(kayden-run-file :which-key "run file")
  "q"   '(:ignore t :which-key "quit")
  "q q" '(save-buffers-kill-emacs :which-key "quit Emacs")
  "l"   '(:ignore t :which-key "git")
  "l g" '(magit-status :which-key "magit")

  "a"   '(:ignore t :which-key "claude")
  "a a" '(claude-code-ide :which-key "start Claude")
  "a t" '(claude-code-ide-toggle :which-key "show/hide")
  "a s" '(claude-code-ide-insert-at-mentioned :which-key "send selection")
  "a m" '(claude-code-ide-menu :which-key "menu")
  "a p" '(claude-code-ide-send-prompt :which-key "quick prompt")
  "a c" '(claude-code-ide-continue :which-key "continue last")
  "a r" '(claude-code-ide-resume :which-key "resume…")
  "a q" '(claude-code-ide-stop :which-key "stop")
  "o"   '(:ignore t :which-key "claude (old opencode keys)")
  "o a" '(claude-code-ide :which-key "start Claude")
  "o t" '(claude-code-ide-toggle :which-key "show/hide")
  "o s" '(claude-code-ide-insert-at-mentioned :which-key "send selection")

  "g"   '(:ignore t :which-key "go")
  "g r" '((lambda () (interactive) (kayden-go "run .")) :which-key "run package")
  "g t" '((lambda () (interactive) (kayden-go "test -v .")) :which-key "test package")
  "g T" '(kayden-go-test-func :which-key "test this func")
  "g a" '((lambda () (interactive) (kayden-go "test ./..." t)) :which-key "test all")
  "g v" '((lambda () (interactive) (kayden-go "vet ./..." t)) :which-key "vet")
  "g m" '((lambda () (interactive) (kayden-go "mod tidy" t)) :which-key "mod tidy")

  "d"   '(:ignore t :which-key "debug")
  "d d" '(dape :which-key "start")
  "d b" '(dape-breakpoint-toggle :which-key "breakpoint")
  "d n" '(dape-next :which-key "next")
  "d s" '(dape-step-in :which-key "step in")
  "d o" '(dape-step-out :which-key "step out")
  "d c" '(dape-continue :which-key "continue")
  "d q" '(dape-quit :which-key "quit")

  "c"   '(:ignore t :which-key "code")
  "c a" '(eglot-code-actions :which-key "action")
  "c r" '(eglot-rename :which-key "rename")
  "c f" '(eglot-format-buffer :which-key "format")
  "c e" '(flymake-show-buffer-diagnostics :which-key "errors")

  "w"   '(:ignore t :which-key "window")
  "w v" '(evil-window-vsplit :which-key "vsplit")
  "w s" '(evil-window-split :which-key "split")
  "w c" '(evil-window-delete :which-key "close")
  "w h" '(evil-window-left :which-key "left")
  "w j" '(evil-window-down :which-key "down")
  "w k" '(evil-window-up :which-key "up")
  "w l" '(evil-window-right :which-key "right")

  "u"   '(:ignore t :which-key "ui")
  "u g" '(kayden-glass-cycle :which-key "glass level")
  "u t" '(consult-theme :which-key "theme")
  "u r" '(kayden-reload :which-key "reload config")
  "h"   '(:ignore t :which-key "help")
  "h k" '(describe-key :which-key "key")
  "h f" '(describe-function :which-key "function")
  "h v" '(describe-variable :which-key "variable")
  "h m" '(describe-mode :which-key "mode"))

;; visual: SPC a s / SPC o s send the selection to Claude
(general-define-key
 :states 'visual :keymaps 'override :prefix "SPC"
 "a s" #'claude-code-ide-insert-at-mentioned
 "o s" #'claude-code-ide-insert-at-mentioned
 "o a" #'claude-code-ide-insert-at-mentioned)

;;; init.el ends here

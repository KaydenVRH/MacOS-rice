;;; early-init.el --- before the first frame is drawn -*- lexical-binding: t -*-

;; Startup speed: no GC while loading, file handlers off until init is done.
(setq gc-cons-threshold most-positive-fixnum
      gc-cons-percentage 0.6)
(defvar kayden--file-name-handler-alist file-name-handler-alist)
(setq file-name-handler-alist nil)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 64 1024 1024)
                  gc-cons-percentage 0.1
                  file-name-handler-alist kayden--file-name-handler-alist)))

(setq load-prefer-newer t
      package-enable-at-startup t
      native-comp-async-report-warnings-errors 'silent
      inhibit-startup-screen t
      inhibit-startup-echo-area-message user-login-name
      initial-scratch-message nil
      frame-inhibit-implied-resize t
      frame-resize-pixelwise t
      window-resize-pixelwise t)

;; ── frame look: no chrome, dusk ground, glass ──────────────────────
;; ns-background-blur / ns-alpha-elements come from emacs-plus's
;; `frame-transparency' patch; on other builds they are just ignored.
(dolist (p '((menu-bar-lines . 0)
             (tool-bar-lines . 0)
             (vertical-scroll-bars . nil)
             (horizontal-scroll-bars . nil)
             (internal-border-width . 14)
             (ns-transparent-titlebar . t)
             (ns-appearance . dark)
             (background-color . "#16122a")
             (foreground-color . "#e4dcf3")
             (width . 140) (height . 45)
             (alpha-background . 0.62)
             (ns-background-blur . 40)
             (ns-alpha-elements ns-alpha-default ns-alpha-fringe ns-alpha-glyphs)))
  (push p default-frame-alist))
(setq menu-bar-mode nil tool-bar-mode nil scroll-bar-mode nil)

;;; early-init.el ends here

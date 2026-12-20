;;; -*- lexical-binding: nil; -*-
(require 'package)
(add-to-list 'package-archives
             '("melpa" . "https://melpa.org/packages/") t)
;(add-to-list 'package-archives
;            '("melpa-stable" . "https://stable.melpa.org/packages/") t)
;(when (< emacs-major-version 24)
  ;; For important compatibility libraries like cl-lib
;  (add-to-list 'package-archives '("gnu" . "http://elpa.gnu.org/packages/")))
(package-initialize)
(setq-default indent-tabs-mode nil)

(when (memq window-system '(mac ns x))
  (exec-path-from-shell-initialize))
 

(add-to-list 'default-frame-alist '(height . 60))
(add-to-list 'default-frame-alist '(width . 120))

;(require 'desktop)
;(desktop-save-mode 1)

;(load-theme #'zenburn t)

;; keys
(global-set-key (kbd "C-\\") "λ")

(global-display-line-numbers-mode)

(use-package nerd-icons
  ;; :custom
  ;; The Nerd Font you want to use in GUI
  ;; "Symbols Nerd Font Mono" is the default and is recommended
  ;; but you can use any other Nerd Font if you want
  ;; (nerd-icons-font-family "Symbols Nerd Font Mono")
  )

;; neotree
(global-set-key [f8] 'neotree-toggle)
(setq neo-theme (if (display-graphic-p) 'icons 'arrow))
(setq neo-autorefresh t)

;; Named workspaces, following Perspective's official setup.
(use-package perspective
  :ensure t
  :bind
  ("C-x C-b" . persp-list-buffers)
  :custom
  (persp-mode-prefix-key (kbd "C-c M-p"))
  (persp-state-default-file
   (expand-file-name "perspective-state" user-emacs-directory))
  :init
  (persp-mode 1)
  :config
  (add-hook 'kill-emacs-hook #'persp-state-save))

;; Reuse the last file chosen with the interactive Perspective save command.
(define-advice persp-state-save (:after (&optional file interactive-p) remember-file)
  (when (and persp-mode interactive-p file)
    (setq persp-state-default-file (expand-file-name file))))

(require 'savehist)
(add-to-list 'savehist-additional-variables 'persp-state-default-file)
(savehist-mode 1)

;; recent files
(recentf-mode 1)
(setq recentf-max-menu-items 25)
(setq recentf-max-saved-items 25)
(global-set-key "\C-x\ \C-r" 'recentf-open-files)

;; Load the Git checkout independently of the same-named NonGNU ELPA package.
(use-package codex-ide-autoloads
  :load-path "site-lisp/codex-ide"
  :demand t
  :config
  (keymap-global-set "C-c C-;" #'codex-ide-menu))

;;;;;;;;;;;;
;; Scheme 
;;;;;;;;;;;;
(autoload 'paredit-mode "paredit"
  "Minor mode for pseudo-structurally editing Lisp code."
  t)

(require 'cmuscheme)
(setq scheme-program-name "/usr/local/bin/scheme")


;; bypass the interactive question and start the default interpreter
(defun scheme-proc ()
  "Return the current Scheme process, starting one if necessary."
  (unless (and scheme-buffer
               (get-buffer scheme-buffer)
               (comint-check-proc scheme-buffer))
    (save-window-excursion
      (run-scheme scheme-program-name)))
  (or (scheme-get-process)
      (error "No current process. See variable `scheme-buffer'")))


(defun scheme-split-window ()
  (cond
   ((= 1 (count-windows))
    (delete-other-windows)
    (split-window-vertically (floor (* 0.68 (window-height))))
    (other-window 1)
    (switch-to-buffer "*scheme*")
    (other-window 1))
   ((not (cl-find "*scheme*"
               (mapcar (lambda (w) (buffer-name (window-buffer w)))
                       (window-list))
               :test 'equal))
    (other-window 1)
    (switch-to-buffer "*scheme*")
    (other-window -1))))


(defun scheme-send-last-sexp-split-window ()
  (interactive)
  (scheme-split-window)
  (scheme-send-last-sexp))


(defun scheme-send-definition-split-window ()
  (interactive)
  (scheme-split-window)
  (scheme-send-definition))

(add-hook 'scheme-mode-hook
  (lambda ()
    (paredit-mode 1)
    (define-key scheme-mode-map (kbd "<f5>") 'scheme-send-last-sexp-split-window)
    (define-key scheme-mode-map (kbd "<f6>") 'scheme-send-definition-split-window)))

(add-hook 'racket-mode-hook
          (lambda () (paredit-mode 1)))


;; SML
;(setenv "PATH" (concat "/usr/local/smlnj/bin:" (getenv "PATH")))
;(setq exec-path (cons "/usr/local/smlnj/bin"  exec-path))

;; Proof General
;; Load company-coq when opening Coq files
;(add-hook 'coq-mode-hook #'company-coq-mode)
;(setq coq-compile-before-require t)

;; geiser
;(setq geiser-default-implementation 'racket)

;; j-bob indentations
(put 'dethm 'scheme-indent-function 2)
(put 'J-Bob/step 'scheme-indent-function 1)
(put 'J-Bob/prove 'scheme-indent-function 1)
(put 'J-Bob/define 'scheme-indent-function 1)

;; paredit
(autoload 'enable-paredit-mode "paredit" "Turn on pseudo-structural editing of Lisp code." t)
(add-hook 'emacs-lisp-mode-hook       #'enable-paredit-mode)
(add-hook 'eval-expression-minibuffer-setup-hook #'enable-paredit-mode)
(add-hook 'ielm-mode-hook             #'enable-paredit-mode)
(add-hook 'lisp-mode-hook             #'enable-paredit-mode)
(add-hook 'lisp-interaction-mode-hook #'enable-paredit-mode)
(add-hook 'scheme-mode-hook           #'enable-paredit-mode)
(add-hook 'racket-mode-hook           #'enable-paredit-mode)

;; acl2
(add-to-list 'load-path "/Users/mxm/workspace/acl2/emacs")
(if (boundp '*acl2-sources-dir*)
    (makunbound '*acl2-sources-dir*))
(add-to-list 'auto-mode-alist '("\\.acl2\\'" .
                                (lambda ()
                                  (lisp-mode)
                                  (load-library "emacs-acl2"))))

;; Haskell
(use-package haskell-mode
  :ensure t
  :mode ("\\.hs\\'" . haskell-mode))

(use-package eglot
  :ensure t
  :config
  (add-hook 'haskell-mode-hook 'eglot-ensure)
  (add-hook 'haskell-mode-hook 'interactive-haskell-mode)
  :config
  (setq-default eglot-workspace-configuration
                '((haskell
                   (plugin
                    (stan
                     (globalOn . :json-false)))))) ;; disable stan
  :custom
  (eglot-autoshutdown t) ;; shutdown language server after closing last file
  (eglot-confirm-server-initiated-edits nil) ;; allow edits without confirmation
  )

;; org
(global-set-key (kbd "C-c l") #'org-store-link)
(global-set-key (kbd "C-c a") #'org-agenda)
(global-set-key (kbd "C-c c") #'org-capture)

;; lean4
;; You need to modify the following line
(setq load-path (cons "/Users/mxm/.emacs.d/lean4-mode" load-path))
(setq lean4-mode-required-packages '(dash flycheck lsp-mode magit-section))

(let ((need-to-refresh t))
  (dolist (p lean4-mode-required-packages)
    (when (not (package-installed-p p))
      (when need-to-refresh
        (package-refresh-contents)
        (setq need-to-refresh nil))
      (package-install p))))

(require 'lean4-mode)
(add-hook 'lean4-mode-hook 'global-display-line-numbers-mode)

(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(codex-ide-cli-extra-flags " -c model_context_window=1000000")
 '(custom-enabled-themes '(zenburn))
 '(custom-safe-themes
   '("5cbeb3d2f07205acf1706c01ee8473458c5cd824af702cc13dc1cdf08d465cd0"
     "833ddce3314a4e28411edf3c6efde468f6f2616fc31e17a62587d6a9255f4633"
     "51ec7bfa54adf5fff5d466248ea6431097f5a18224788d0bd7eb1257a4f7b773"
     "0f9a1b7a0f1d09544668297c1f04e5a5452ae1f4cf69f11b125f4cff1d54783d"
     "efcecf09905ff85a7c80025551c657299a4d18c5fcfedd3b2f2b6287e4edd659"
     "57a29645c35ae5ce1660d5987d3da5869b048477a7801ce7ab57bfb25ce12d3e"
     "285d1bf306091644fb49993341e0ad8bafe57130d9981b680c1dbd974475c5c7"
     "806dd05c68b646416d686fc45d1ed7e6a173511e2548cd62150473fe5149f66c"
     "2b0fcc7cc9be4c09ec5c75405260a85e41691abb1ee28d29fcd5521e4fca575b"
     "7fea145741b3ca719ae45e6533ad1f49b2a43bf199d9afaee5b6135fd9e6f9b8"
     "cffbae32e5e3859f671c4b1dc2a0d95a4a6f2d071f7d9b9adbe66aaf1a865008"
     default))
 '(eglot-confirm-server-edits nil nil nil "Customized with use-package eglot")
 '(global-display-line-numbers-mode t)
 '(package-selected-packages
   '(all-the-icons all-the-icons-completion all-the-icons-nerd-fonts
                   company-coq exec-path-from-shell flycheck
                   haskell-mode lsp-mode magit magit-section memoize
                   neotree nerd-icons-completion paredit proof-general
                   racket-mode rebecca-theme sml-mode solarized-theme
                   zenburn-theme))
 '(tool-bar-mode nil))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )

;; acl2
(load "/Users/mxm/workspace/acl2/books/emacs/emacs-acl2.el")

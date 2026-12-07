;;; expui-icons-dired.el --- expui-icons for Dired and dired-sidebar -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Lufei Wang

;; Author: Lufei Wang <wwulfric@gmail.com>
;; Assisted-by: Claude:claude-opus-5-5
;; URL: https://github.com/wwulfric/expui-icons
;; SPDX-License-Identifier: Apache-2.0

;; Licensed under the Apache License, Version 2.0 (the "License");
;; you may not use this file except in compliance with the License.
;; You may obtain a copy of the License at
;;
;;     http://www.apache.org/licenses/LICENSE-2.0
;;
;; Unless required by applicable law or agreed to in writing, software
;; distributed under the License is distributed on an "AS IS" BASIS,
;; WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
;; See the License for the specific language governing permissions and
;; limitations under the License.

;;; Commentary:

;; Shows expui-icons in Dired buffers, including dired-sidebar and
;; dired-subtree expansions.  Replaces all-the-icons-dired.
;;
;;   (require 'expui-icons-dired)
;;   (setq dired-sidebar-theme 'none)   ; stop dired-sidebar adding its own icons
;;   (add-hook 'dired-sidebar-mode-hook #'expui-icons-dired-mode)
;;   ;; Optional, for ordinary Dired buffers too:
;;   ;; (add-hook 'dired-mode-hook #'expui-icons-dired-mode)

;;; Code:

(require 'dired)
(require 'expui-icons)

(defgroup expui-icons-dired nil
  "Show expui-icons in Dired."
  :group 'expui-icons)

(defcustom expui-icons-dired-remote nil
  "Non-nil to show icons in remote (TRAMP) directories too.
Off by default because checking whether each entry is a directory
is slow over a network connection."
  :type 'boolean)

(defun expui-icons-dired--remove ()
  "Remove all icon overlays from the current buffer."
  (remove-overlays (point-min) (point-max) 'expui-icons-dired t))

(defun expui-icons-dired--add (&optional start end)
  "Add icons to the file lines between START and END."
  (save-excursion
    (goto-char (or start (point-min)))
    (let ((end (copy-marker (or end (point-max)))))
      (while (< (point) end)
        (when (dired-move-to-filename nil)
          (let ((file (dired-get-filename nil t)))
            (when (and file
                       (not (member (file-name-nondirectory file) '("." ".."))))
              (let ((icon (expui-icons-icon-for-file
                           file :directory (file-directory-p file)))
                    ;; Covers the first character of the name, so the
                    ;; overlay disappears with the line when a subtree
                    ;; is collapsed.
                    (ov (make-overlay (point) (1+ (point)))))
                (overlay-put ov 'expui-icons-dired t)
                (overlay-put ov 'evaporate t)
                (overlay-put ov 'before-string (concat icon " "))))))
        (forward-line 1))
      (set-marker end nil))))

(defun expui-icons-dired--refresh ()
  "Redraw every icon in the current Dired buffer."
  (when (and (derived-mode-p 'dired-mode)
             ;; Nil while a mode hook runs before (re)reading the listing,
             ;; e.g. when `dired-sidebar-mode' (derived from `dired-mode')
             ;; wipes the buffer-local state of an already-filled buffer;
             ;; `dired-get-filename' would then signal "No subdir-alist".
             ;; `dired-after-readin-hook' draws the icons once it's read.
             dired-subdir-alist
             (or expui-icons-dired-remote
                 (not (file-remote-p default-directory))))
    (expui-icons-dired--remove)
    (expui-icons-dired--add)))

(defun expui-icons-dired--after-subtree-insert ()
  "Add icons to the subtree dired-subtree just inserted."
  (if (fboundp 'dired-subtree--get-ov)
      (let ((ov (dired-subtree--get-ov)))
        (if ov
            (expui-icons-dired--add (overlay-start ov) (overlay-end ov))
          (expui-icons-dired--refresh)))
    (expui-icons-dired--refresh)))

;;;###autoload
(define-minor-mode expui-icons-dired-mode
  "Show expui-icons next to file names in Dired."
  :lighter nil
  (if expui-icons-dired-mode
      (progn
        (add-hook 'dired-after-readin-hook #'expui-icons-dired--refresh nil t)
        (add-hook 'dired-subtree-after-insert-hook
                  #'expui-icons-dired--after-subtree-insert nil t)
        (expui-icons-dired--refresh))
    (remove-hook 'dired-after-readin-hook #'expui-icons-dired--refresh t)
    (remove-hook 'dired-subtree-after-insert-hook
                 #'expui-icons-dired--after-subtree-insert t)
    (expui-icons-dired--remove)))

(provide 'expui-icons-dired)
;;; expui-icons-dired.el ends here
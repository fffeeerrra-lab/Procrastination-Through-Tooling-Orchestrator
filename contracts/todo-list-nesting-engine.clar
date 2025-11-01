;; title: todo-list-nesting-engine
;; version: 1.0.0
;; summary: Create todos and optionally nest them with cycle protection.
;; description: Minimal nested todo engine with ownership, done flags, re-parenting and depth queries.

;; ----------------------------
;; constants and errors
(define-constant ERR-NOT-OWNER u200)
(define-constant ERR-TODO-NOT-FOUND u201)
(define-constant ERR-BAD-TITLE u202)
(define-constant ERR-CYCLE u203)
(define-constant MAX-TITLE-LEN u64)
(define-constant MAX-DEPTH u50)

;; ----------------------------
;; storage
(define-data-var next-id uint u1)

(define-map todos
  { id: uint }
  { owner: principal,
    title: (string-ascii 64),
    done: bool,
    parent: (optional uint) })

;; ----------------------------
;; helpers
(define-read-only (exists (id uint))
  (is-some (map-get? todos { id: id })))


(define-private (assert-owner (id uint))
  (match (map-get? todos { id: id })
    t (if (is-eq (get owner t) tx-sender)
          (ok true)
          (err ERR-NOT-OWNER))
    (err ERR-TODO-NOT-FOUND)))

(define-read-only (parent-of (id uint))
  (match (map-get? todos { id: id }) t (get parent t) none))


;; ----------------------------
;; public API
(define-public (create (title (string-ascii 64)) (parent (optional uint)))
  (begin
    (asserts! (> (len title) u0) (err ERR-BAD-TITLE))
    (let ((new-id (var-get next-id)))
      (match parent
        p (begin
            (asserts! (exists p) (err ERR-TODO-NOT-FOUND))
            ;; enforce DAG by requiring parent id < child id
            (asserts! (< p new-id) (err ERR-CYCLE)))
        true)
      (map-insert todos { id: new-id }
        { owner: tx-sender,
          title: title,
          done: false,
          parent: parent })
      (var-set next-id (+ new-id u1))
      (ok new-id))))

(define-public (mark-done (id uint))
  (begin
    (unwrap! (assert-owner id) (err ERR-NOT-OWNER))
    (match (map-get? todos { id: id })
      t (begin
          (map-set todos { id: id }
            { owner: (get owner t),
              title: (get title t),
              done: true,
              parent: (get parent t) })
          (ok true))
      (err ERR-TODO-NOT-FOUND))))

(define-public (set-parent (id uint) (maybe-parent (optional uint)))
  (begin
    (unwrap! (assert-owner id) (err ERR-NOT-OWNER))
    ;; if setting a parent, validate existence and acyclicity via parent<child rule
    (match maybe-parent
      p (begin
          (asserts! (exists p) (err ERR-TODO-NOT-FOUND))
          (asserts! (< p id) (err ERR-CYCLE)))
      true)
    (match (map-get? todos { id: id })
      t (begin
          (map-set todos { id: id }
            { owner: (get owner t),
              title: (get title t),
              done: (get done t),
              parent: maybe-parent })
          (ok true))
      (err ERR-TODO-NOT-FOUND))))

;; ----------------------------
;; views
(define-read-only (get-todo (id uint))
  (map-get? todos { id: id }))

(define-read-only (is-done (id uint))
  (match (map-get? todos { id: id }) t (get done t) false))


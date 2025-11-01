;; title: yak-shave-budget-allocator
;; version: 1.0.0
;; summary: Assigns sprint points to increasingly irrelevant setup tasks.
;; description: Minimal allocator that tracks tasks, owners, points and closure state.

;; ----------------------------
;; constants and error codes
(define-constant ERR-NOT-AUTHORIZED u100)
(define-constant ERR-TASK-EXISTS u101)
(define-constant ERR-TASK-NOT-FOUND u102)
(define-constant ERR-TASK-CLOSED u103)
(define-constant ERR-BAD-TITLE u104)
(define-constant MAX-TITLE-LEN u64)

;; ----------------------------
;; storage
(define-data-var admin principal tx-sender)
(define-data-var total-points uint u0)

(define-map tasks
  { id: uint }
  { owner: principal,
    title: (string-ascii 64),
    points: uint,
    closed: bool })

;; ----------------------------
;; helpers
(define-read-only (is-admin (who principal))
  (is-eq who (var-get admin)))

(define-private (assert-admin)
  (begin
    (asserts! (is-admin tx-sender) (err ERR-NOT-AUTHORIZED))
    (ok true)))

(define-read-only (task-exists (id uint))
  (is-some (map-get? tasks { id: id })))

(define-read-only (is-closed (id uint))
  (match (map-get? tasks { id: id })
    task (get closed task)
    false))

;; ----------------------------
;; public admin controls
(define-public (transfer-admin (new-admin principal))
  (begin
    (unwrap! (assert-admin) (err ERR-NOT-AUTHORIZED))
    (var-set admin new-admin)
    (ok true)))

(define-public (add-task (id uint) (title (string-ascii 64)) (owner principal))
  (begin
    (unwrap! (assert-admin) (err ERR-NOT-AUTHORIZED))
    (asserts! (> (len title) u0) (err ERR-BAD-TITLE))
    (asserts! (not (task-exists id)) (err ERR-TASK-EXISTS))
    (map-insert tasks { id: id }
      { owner: owner,
        title: title,
        points: u0,
        closed: false })
    (ok true)))

(define-public (set-owner (id uint) (new-owner principal))
  (begin
    (unwrap! (assert-admin) (err ERR-NOT-AUTHORIZED))
    (match (map-get? tasks { id: id })
      task
        (begin
          (map-set tasks { id: id }
            { owner: new-owner,
              title: (get title task),
              points: (get points task),
              closed: (get closed task) })
          (ok true))
      (err ERR-TASK-NOT-FOUND))))

(define-public (close-task (id uint))
  (begin
    (unwrap! (assert-admin) (err ERR-NOT-AUTHORIZED))
    (match (map-get? tasks { id: id })
      task
        (begin
          (asserts! (not (get closed task)) (err ERR-TASK-CLOSED))
          (map-set tasks { id: id }
            { owner: (get owner task),
              title: (get title task),
              points: (get points task),
              closed: true })
          (ok true))
      (err ERR-TASK-NOT-FOUND))))

(define-public (allocate (id uint) (points uint))
  (begin
    (unwrap! (assert-admin) (err ERR-NOT-AUTHORIZED))
    (match (map-get? tasks { id: id })
      task
        (begin
          (asserts! (not (get closed task)) (err ERR-TASK-CLOSED))
          (let ((new-points (+ (get points task) points)))
            (map-set tasks { id: id }
              { owner: (get owner task),
                title: (get title task),
                points: new-points,
                closed: (get closed task) })
            (var-set total-points (+ (var-get total-points) points))
            (ok new-points)))
      (err ERR-TASK-NOT-FOUND))))

(define-public (revoke-points (id uint) (points uint))
  (begin
    (unwrap! (assert-admin) (err ERR-NOT-AUTHORIZED))
    (match (map-get? tasks { id: id })
      task
        (begin
          (asserts! (not (get closed task)) (err ERR-TASK-CLOSED))
          (let ((current (get points task)))
            (asserts! (>= current points) (err ERR-TASK-NOT-FOUND))
            (let ((new-points (- current points)))
              (map-set tasks { id: id }
                { owner: (get owner task),
                  title: (get title task),
                  points: new-points,
                  closed: (get closed task) })
              (var-set total-points (- (var-get total-points) points))
              (ok new-points))))
      (err ERR-TASK-NOT-FOUND))))

;; ----------------------------
;; read-only views
(define-read-only (get-task (id uint))
  (map-get? tasks { id: id }))

(define-read-only (get-total)
  (var-get total-points))

(define-read-only (get-admin)
  (var-get admin))

;; quick project summary tuple
(define-read-only (summary)
  { admin: (var-get admin), total: (var-get total-points) })

;; sanity: returns true if the task is open
(define-read-only (is-open (id uint))
  (match (map-get? tasks { id: id })
    t (not (get closed t))
    false))

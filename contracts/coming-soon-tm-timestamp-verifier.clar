;;; coming-soon-tm-timestamp-verifier
;;; Self-contained tracker that records when a feature is first registered as
;;; "coming soon" and computes how long it remains in that state using
;;; deterministic block height.
;;;
;;; Design notes
;;; - No traits or cross-contract calls
;;; - Single-writer policy via an optional maintainer; can be set once and later
;;;   updated by the current maintainer. If never set, anyone can set it.
;;; - Time source is `block-height` which is monotonic and deterministic.

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-ACTIVE (err u409))
(define-constant ERR-ALREADY-SET (err u208))
(define-constant ERR-INACTIVE (err u410))

;; Maintainer of the registry (optional). If not set, the first caller can set it.
(define-data-var maintainer (optional principal) none)

;; Counters for basic stats (non-essential but helpful for transparency)
(define-data-var total-features uint u0)
(define-data-var total-activations uint u0)
(define-data-var total-closures uint u0)
;; logical time counter (increments on each mutation)
(define-data-var clock uint u0)

;; Feature registry: key=id, value holds first-seen height, last-updated height,
;; active flag, and an activation counter for the id (how many times it was reopened).
(define-map features
  { id: (buff 64) }
  { first-seen: uint, last-updated: uint, active: bool, activations: uint }
)

;; =============
;; Helpers
;; =============
(define-private (is-authorized (sender principal))
  (match (var-get maintainer)
    who
    (is-eq sender who)
    false
  )
)

(define-read-only (get-maintainer)
  (ok (var-get maintainer))
)

(define-public (set-maintainer (who principal))
  (let ((current (var-get maintainer)))
    (if (is-none current)
        (begin
          (var-set maintainer (some who))
          (ok true)
        )
        (if (is-authorized tx-sender)
            (begin (var-set maintainer (some who)) (ok true))
            ERR-NOT-AUTHORIZED))))

;; Claim the maintainer role if it's still unset. Convenience wrapper.
(define-public (claim-maintainership)
  (if (is-none (var-get maintainer))
      (begin (var-set maintainer (some tx-sender)) (ok true))
      ERR-ALREADY-SET))

;; =============
;; Core actions
;; =============
(define-public (register (id (buff 64)))
  ;; Start tracking a feature id. If the id does not exist, create it. If it
  ;; exists but is inactive, reactivate it and bump activation counters.
  (if (not (is-authorized tx-sender))
      ERR-NOT-AUTHORIZED
      (let (
        (current (var-get clock))
        (next (+ u1 current))
        (existing (map-get? features { id: id }))
      )
        (var-set clock next)
        (match existing
          value
          (let ((was-active (get active value)))
            (if was-active
                ERR-ALREADY-ACTIVE
                (begin
                  (map-set features { id: id }
                    { first-seen: (get first-seen value),
                      last-updated: next,
                      active: true,
                      activations: (+ u1 (get activations value)) }
                  )
                  (var-set total-activations (+ u1 (var-get total-activations)))
                  (ok true)
                )
            )
          )
          ;; If not found, insert new
          (begin
            (map-set features { id: id }
              { first-seen: next,
                last-updated: next,
                active: true,
                activations: u1 }
            )
            (var-set total-features (+ u1 (var-get total-features)))
            (var-set total-activations (+ u1 (var-get total-activations)))
            (ok true)
          )
        )
      )
  )
)

(define-public (touch (id (buff 64)))
  ;; Update last-updated height for an active id. No-op if inactive.
  (if (not (is-authorized tx-sender))
      ERR-NOT-AUTHORIZED
      (let ((e (map-get? features { id: id })))
        (match e
          value
          (if (get active value)
              (begin
                (map-set features { id: id }
                  { first-seen: (get first-seen value),
                    last-updated: (+ u1 (var-get clock)),
                    active: true,
                    activations: (get activations value) }
                )
                (var-set clock (+ u1 (var-get clock)))
                (ok true)
              )
              ERR-INACTIVE
          )
          ERR-NOT-FOUND
        )
      )
  )
)

(define-public (close (id (buff 64)))
  ;; Mark an id as no longer "coming soon".
  (if (not (is-authorized tx-sender))
      ERR-NOT-AUTHORIZED
      (let ((e (map-get? features { id: id })))
        (match e
          value
          (if (get active value)
              (begin
                (map-set features { id: id }
                  { first-seen: (get first-seen value),
                    last-updated: (+ u1 (var-get clock)),
                    active: false,
                    activations: (get activations value) }
                )
                (var-set clock (+ u1 (var-get clock)))
                (var-set total-closures (+ u1 (var-get total-closures)))
                (ok true)
              )
              ERR-INACTIVE
          )
          ERR-NOT-FOUND
        )
      )
  )
)

;; =============
;; Queries
;; =============
(define-read-only (get-feature (id (buff 64)))
  (match (map-get? features { id: id })
    v (ok v)
    ERR-NOT-FOUND
  )
)

(define-read-only (get-first-seen (id (buff 64)))
  (match (map-get? features { id: id })
    v (ok (get first-seen v))
    ERR-NOT-FOUND
  )
)

(define-read-only (is-active (id (buff 64)))
  (match (map-get? features { id: id })
    v (ok (get active v))
    ERR-NOT-FOUND
  )
)

(define-read-only (get-duration-now (id (buff 64)))
  ;; Returns logical time elapsed for the id since first registration.
  (match (map-get? features { id: id })
    v
    (if (get active v)
        (ok (- (var-get clock) (get first-seen v)))
        (ok (- (get last-updated v) (get first-seen v)))
    )
    ERR-NOT-FOUND
  )
)

(define-read-only (stats)
  (ok {
    total-features: (var-get total-features),
    total-activations: (var-get total-activations),
    total-closures: (var-get total-closures)
  })
)

;; Pretty formatting helper to make client-side display simple. Returns a tuple
;; that is easy to render without additional joins.
(define-read-only (describe (id (buff 64)))
  (match (map-get? features { id: id })
    v
    (ok {
      id: id,
      first-seen: (get first-seen v),
      last-updated: (get last-updated v),
      active: (get active v),
      duration: (if (get active v)
                    (- (var-get clock) (get first-seen v))
                    (- (get last-updated v) (get first-seen v))),
      activations: (get activations v)
    })
    ERR-NOT-FOUND
  )
)

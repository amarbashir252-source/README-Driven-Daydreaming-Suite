;;; contribution-guidelines-irony-detector
;;; A tongue-in-cheek contract that detects when a project exhibits mild irony:
;;; having CONTRIBUTING.md while having zero stars and at most one contributor.
;;; All inputs are provided by a designated maintainer to keep the contract
;;; self-contained and deterministic.

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-RANGE (err u422))

(define-data-var maintainer (optional principal) none)

;; signals
(define-data-var stars uint u0)
(define-data-var contributors uint u0)
(define-data-var has-contrib bool false)
(define-data-var last-updated uint u0)
(define-data-var epoch uint u0)

;; =============
;; Admin wiring
;; =============
(define-private (is-authorized (sender principal))
  (match (var-get maintainer)
    p
    (is-eq p sender)
    false
  )
)

(define-read-only (get-maintainer)
  (ok (var-get maintainer))
)

(define-public (set-maintainer (who principal))
  (let ((m (var-get maintainer)))
    (if (is-none m)
        (begin (var-set maintainer (some who)) (ok true))
        (if (is-authorized tx-sender)
            (begin (var-set maintainer (some who)) (ok true))
            ERR-NOT-AUTHORIZED))))

(define-public (claim-maintainership)
  (if (is-none (var-get maintainer))
      (begin (var-set maintainer (some tx-sender)) (ok true))
      (err u208)))

;; =============
;; Mutations
;; =============
(define-private (touch!)
  (let ((next (+ u1 (var-get epoch))))
    (var-set epoch next)
    (var-set last-updated next)
  )
)

(define-public (set-stars (n uint))
  (if (not (is-authorized tx-sender))
      ERR-NOT-AUTHORIZED
      (begin (var-set stars n) (touch!) (ok true))))

(define-public (set-contributors (n uint))
  (if (not (is-authorized tx-sender))
      ERR-NOT-AUTHORIZED
      (begin (var-set contributors n) (touch!) (ok true))))

(define-public (set-has-contrib (flag bool))
  (if (not (is-authorized tx-sender))
      ERR-NOT-AUTHORIZED
      (begin (var-set has-contrib flag) (touch!) (ok true))))

(define-public (set-all (n-stars uint) (n-contrib uint) (flag bool))
  (if (not (is-authorized tx-sender))
      ERR-NOT-AUTHORIZED
      (begin
        (var-set stars n-stars)
        (var-set contributors n-contrib)
        (var-set has-contrib flag)
        (touch!)
        (ok true))))

;; =============
;; Queries
;; =============
(define-read-only (is-ironic)
(ok (and (var-get has-contrib)
           (is-eq (var-get stars) u0)
           (<= (var-get contributors) u1))))

(define-read-only (score)
  ;; A tiny derived score for fun: start with 0, add 50 for has-contrib,
  ;; subtract stars (capped), add 50 if <=1 contributors. Range 0..100.
  (let (
    (base (if (var-get has-contrib) u50 u0))
    (penalty (if (> (var-get stars) u50) u50 (var-get stars)))
    (solo (if (<= (var-get contributors) u1) u50 u0))
  )
    (ok (- (+ base solo) penalty))
  )
)

(define-read-only (summary)
  (let (
    (hc (var-get has-contrib))
    (st (var-get stars))
    (cc (var-get contributors))
    (base (if (var-get has-contrib) u50 u0))
    (penalty (if (> (var-get stars) u50) u50 (var-get stars)))
    (solo (if (<= (var-get contributors) u1) u50 u0))
  )
    (ok {
      stars: st,
      contributors: cc,
      has-contrib: hc,
      is-ironic: (and hc (is-eq st u0) (<= cc u1)),
      score: (- (+ base solo) penalty),
      last-updated: (var-get last-updated)
    })
  )
)

(define-read-only (explain)
  (let (
    (hc (var-get has-contrib))
    (st (var-get stars))
    (cc (var-get contributors))
  )
    (ok {
reason: (if (and hc (is-eq st u0) (<= cc u1)) u1 u0),
      details: {
        has-contributing-md: hc,
zero-stars: (is-eq st u0),
        at-most-one-contributor: (<= cc u1)
      }
    })
  )
)

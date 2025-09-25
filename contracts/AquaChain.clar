;; AquaChain: Water Resource Distribution System
;; Version: 1.0.0

(define-data-var distribution-coordinator principal tx-sender)
(define-data-var water-reserves uint u0)
(define-data-var conservation-rate uint u88) ;; conservation points per assessment cycle
(define-data-var last-conservation-review uint u0) ;; last block when conservation was reviewed

(define-map consumer-water-usage principal uint)

;; Helper function to ensure only the distribution coordinator can perform certain actions
(define-private (is-distribution-coordinator (caller principal))
  (begin
    (asserts! (is-eq caller (var-get distribution-coordinator)) (err u600))
    (ok true)))

;; Initialize the water distribution platform
(define-public (establish-water-network (coordinator principal))
  (begin
    (asserts! (is-none (map-get? consumer-water-usage coordinator)) (err u601))
    (var-set distribution-coordinator coordinator)
    (ok "AquaChain water network established")))

;; Record water consumption
(define-public (record-water-consumption (gallons uint))
  (begin
    (asserts! (> gallons u0) (err u602))
    (let ((current-usage (default-to u0 (map-get? consumer-water-usage tx-sender))))
      (map-set consumer-water-usage tx-sender (+ current-usage gallons))
      (var-set water-reserves (+ (var-get water-reserves) gallons))
      (ok (+ current-usage gallons)))))

;; Assess conservation rates for all consumers
(define-public (assess-water-conservation)
  (begin
    (try! (is-distribution-coordinator tx-sender))
    (let ((current-block stacks-block-height)
          (previous-review (var-get last-conservation-review)))
      (asserts! (> current-block previous-review) (err u603))
      ;; Calculate conservation based on blocks elapsed
      (let ((elapsed (- current-block previous-review))
            (total-conservation (* elapsed (var-get conservation-rate))))
        (var-set last-conservation-review current-block)
        (var-set water-reserves (+ (var-get water-reserves) total-conservation))
        (ok total-conservation)))))

;; Distribute water and claim conservation premiums
(define-public (distribute-conservation-premium)
  (begin
    (let ((consumer-usage (default-to u0 (map-get? consumer-water-usage tx-sender))))
      (asserts! (> consumer-usage u0) (err u604))
      (let ((total-reserves (var-get water-reserves))
            (new-conservation (* (var-get conservation-rate) (- stacks-block-height (var-get last-conservation-review))))
            (usage-ratio (/ (* consumer-usage u100000) total-reserves)))
        ;; Calculate premium based on usage ratio
        (let ((premium-amount (/ (* usage-ratio new-conservation) u100000)))
          (map-delete consumer-water-usage tx-sender)
          (var-set water-reserves (- (var-get water-reserves) consumer-usage))
          (ok (+ consumer-usage premium-amount)))))))

;; Read-only functions
(define-read-only (get-consumer-water-usage (consumer principal))
  (default-to u0 (map-get? consumer-water-usage consumer)))

(define-read-only (get-distribution-stats)
  {
    coordinator: (var-get distribution-coordinator),
    total-reserves: (var-get water-reserves),
    conservation-rate: (var-get conservation-rate),
    last-review: (var-get last-conservation-review)
  })

(define-read-only (get-water-reserves)
  (var-get water-reserves))
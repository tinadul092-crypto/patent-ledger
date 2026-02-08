;; Patent Registry - Immutable Invention Ledger
;; A decentralized system for publishing and timestamping inventions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-not-owner (err u104))
(define-constant err-already-challenged (err u105))
(define-constant err-no-active-challenge (err u106))
(define-constant err-already-revealed (err u107))
(define-constant err-invalid-proof (err u108))
(define-constant err-dispute-pending (err u109))

;; Data Variables
(define-data-var invention-counter uint u0)
(define-data-var challenge-counter uint u0)
(define-data-var amendment-counter uint u0)

;; License type constants
(define-constant license-type-open-source u1)
(define-constant license-type-commercial u2)
(define-constant license-type-restrictive u3)
(define-constant license-type-public-domain u4)

;; Data Maps
(define-map inventions
  uint
  {
    title: (string-ascii 256),
    abstract: (string-utf8 1024),
    technical-description: (string-utf8 2048),
    inventor: principal,
    co-inventors: (list 10 principal),
    category: (string-ascii 64),
    registration-height: uint,
    document-hash: (buff 32),
    is-private: bool,
    revealed-height: (optional uint),
    status: (string-ascii 32)
  }
)

(define-map invention-ownership
  uint
  {
    current-owner: principal,
    transfer-count: uint,
    last-transfer-height: uint
  }
)

(define-map ownership-history
  { invention-id: uint, transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-height: uint,
    transfer-note: (string-ascii 256)
  }
)

(define-map license-terms
  uint
  {
    license-type: uint,
    commercial-allowed: bool,
    attribution-required: bool,
    royalty-percentage: uint,
    restrictions: (string-ascii 512),
    set-at-height: uint
  }
)

(define-map amendments
  { invention-id: uint, amendment-index: uint }
  {
    amendment-description: (string-utf8 1024),
    amended-at-height: uint,
    amended-by: principal,
    amendment-reason: (string-ascii 256)
  }
)

(define-map inventor-registry
  { inventor: principal, index: uint }
  uint
)

(define-map inventor-count
  principal
  uint
)

(define-map challenges
  uint
  {
    invention-id: uint,
    challenger: principal,
    challenge-reason: (string-utf8 512),
    challenge-height: uint,
    evidence-hash: (buff 32),
    status: (string-ascii 32),
    resolution: (optional (string-utf8 512)),
    resolved-at-height: (optional uint)
  }
)

(define-map invention-challenges
  uint
  (list 5 uint)
)

(define-map private-invention-commitments
  uint
  {
    commitment-hash: (buff 32),
    registered-height: uint,
    inventor: principal
  }
)

(define-map category-inventions
  { category: (string-ascii 64), index: uint }
  uint
)

(define-map category-count
  (string-ascii 64)
  uint
)

;; Private Functions
(define-private (is-invention-owner (invention-id uint) (caller principal))
  (match (map-get? invention-ownership invention-id)
    ownership (is-eq (get current-owner ownership) caller)
    false
  )
)

(define-private (increment-invention-counter)
  (let ((current (var-get invention-counter)))
    (var-set invention-counter (+ current u1))
    current
  )
)

(define-private (increment-challenge-counter)
  (let ((current (var-get challenge-counter)))
    (var-set challenge-counter (+ current u1))
    current
  )
)

(define-private (add-to-inventor-registry (inventor principal) (invention-id uint))
  (let (
    (current-count (default-to u0 (map-get? inventor-count inventor)))
  )
    (map-set inventor-registry { inventor: inventor, index: current-count } invention-id)
    (map-set inventor-count inventor (+ current-count u1))
    true
  )
)

(define-private (add-to-category-index (category (string-ascii 64)) (invention-id uint))
  (let (
    (current-count (default-to u0 (map-get? category-count category)))
  )
    (map-set category-inventions { category: category, index: current-count } invention-id)
    (map-set category-count category (+ current-count u1))
    true
  )
)

(define-private (record-ownership-transfer 
  (invention-id uint) 
  (from principal) 
  (to principal) 
  (note (string-ascii 256))
  (transfer-index uint)
  (height uint))
  (map-set ownership-history
    { invention-id: invention-id, transfer-index: transfer-index }
    {
      from-owner: from,
      to-owner: to,
      transfer-height: height,
      transfer-note: note
    }
  )
)

;; Public Functions
(define-public (register-invention
  (title (string-ascii 256))
  (abstract (string-utf8 1024))
  (technical-description (string-utf8 2048))
  (co-inventors (list 10 principal))
  (category (string-ascii 64))
  (document-hash (buff 32))
  (is-private bool))
  (let (
    (invention-id (increment-invention-counter))
    (inventor tx-sender)
    (current-height stacks-block-height)
  )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len abstract) u0) err-invalid-input)
    
    (map-set inventions invention-id
      {
        title: title,
        abstract: abstract,
        technical-description: technical-description,
        inventor: inventor,
        co-inventors: co-inventors,
        category: category,
        registration-height: current-height,
        document-hash: document-hash,
        is-private: is-private,
        revealed-height: none,
        status: "active"
      }
    )
    
    (map-set invention-ownership invention-id
      {
        current-owner: inventor,
        transfer-count: u0,
        last-transfer-height: current-height
      }
    )
    
    (add-to-inventor-registry inventor invention-id)
    (add-to-category-index category invention-id)
    
    (if is-private
      (map-set private-invention-commitments invention-id
        {
          commitment-hash: document-hash,
          registered-height: current-height,
          inventor: inventor
        }
      )
      true
    )
    
    (ok invention-id)
  )
)

(define-public (transfer-ownership
  (invention-id uint)
  (new-owner principal)
  (transfer-note (string-ascii 256)))
  (let (
    (ownership-data (unwrap! (map-get? invention-ownership invention-id) err-not-found))
    (current-owner (get current-owner ownership-data))
    (transfer-count (get transfer-count ownership-data))
    (current-height stacks-block-height)
  )
    (asserts! (is-eq tx-sender current-owner) err-not-owner)
    (asserts! (not (is-eq current-owner new-owner)) err-invalid-input)
    
    (record-ownership-transfer invention-id current-owner new-owner transfer-note transfer-count current-height)
    
    (map-set invention-ownership invention-id
      {
        current-owner: new-owner,
        transfer-count: (+ transfer-count u1),
        last-transfer-height: current-height
      }
    )
    
    (ok true)
  )
)

(define-public (update-invention
  (invention-id uint)
  (new-technical-description (string-utf8 1024))
  (amendment-reason (string-ascii 256)))
  (let (
    (invention (unwrap! (map-get? inventions invention-id) err-not-found))
    (amendment-id (var-get amendment-counter))
    (current-height stacks-block-height)
  )
    (asserts! (is-invention-owner invention-id tx-sender) err-not-owner)
    (asserts! (is-eq (get status invention) "active") err-unauthorized)
    
    (map-set amendments
      { invention-id: invention-id, amendment-index: amendment-id }
      {
        amendment-description: new-technical-description,
        amended-at-height: current-height,
        amended-by: tx-sender,
        amendment-reason: amendment-reason
      }
    )
    
    (var-set amendment-counter (+ amendment-id u1))
    (ok amendment-id)
  )
)

(define-public (set-license-terms
  (invention-id uint)
  (license-type uint)
  (commercial-allowed bool)
  (attribution-required bool)
  (royalty-percentage uint)
  (restrictions (string-ascii 512)))
  (let (
    (invention (unwrap! (map-get? inventions invention-id) err-not-found))
    (current-height stacks-block-height)
  )
    (asserts! (is-invention-owner invention-id tx-sender) err-not-owner)
    (asserts! (<= royalty-percentage u100) err-invalid-input)
    (asserts! (or 
      (is-eq license-type license-type-open-source)
      (is-eq license-type license-type-commercial)
      (is-eq license-type license-type-restrictive)
      (is-eq license-type license-type-public-domain)
    ) err-invalid-input)
    
    (map-set license-terms invention-id
      {
        license-type: license-type,
        commercial-allowed: commercial-allowed,
        attribution-required: attribution-required,
        royalty-percentage: royalty-percentage,
        restrictions: restrictions,
        set-at-height: current-height
      }
    )
    
    (ok true)
  )
)

(define-public (challenge-invention
  (invention-id uint)
  (challenge-reason (string-utf8 512))
  (evidence-hash (buff 32)))
  (let (
    (invention (unwrap! (map-get? inventions invention-id) err-not-found))
    (challenge-id (increment-challenge-counter))
    (existing-challenges (default-to (list) (map-get? invention-challenges invention-id)))
    (current-height stacks-block-height)
  )
    (asserts! (not (is-invention-owner invention-id tx-sender)) err-unauthorized)
    (asserts! (is-eq (get status invention) "active") err-unauthorized)
    
    (map-set challenges challenge-id
      {
        invention-id: invention-id,
        challenger: tx-sender,
        challenge-reason: challenge-reason,
        challenge-height: current-height,
        evidence-hash: evidence-hash,
        status: "pending",
        resolution: none,
        resolved-at-height: none
      }
    )
    
    (map-set invention-challenges invention-id 
      (unwrap! (as-max-len? (append existing-challenges challenge-id) u5) err-already-challenged)
    )
    
    (ok challenge-id)
  )
)

(define-public (resolve-dispute
  (challenge-id uint)
  (resolution (string-utf8 512))
  (uphold-challenge bool))
  (let (
    (challenge (unwrap! (map-get? challenges challenge-id) err-not-found))
    (invention-id (get invention-id challenge))
    (invention (unwrap! (map-get? inventions invention-id) err-not-found))
    (current-height stacks-block-height)
  )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status challenge) "pending") err-no-active-challenge)
    
    (map-set challenges challenge-id
      (merge challenge {
        status: "resolved",
        resolution: (some resolution),
        resolved-at-height: (some current-height)
      })
    )
    
    (if uphold-challenge
      (map-set inventions invention-id
        (merge invention { status: "challenged" })
      )
      true
    )
    
    (ok true)
  )
)

(define-public (reveal-private-invention
  (invention-id uint)
  (revelation-proof (buff 32)))
  (let (
    (invention (unwrap! (map-get? inventions invention-id) err-not-found))
    (commitment (unwrap! (map-get? private-invention-commitments invention-id) err-not-found))
    (current-height stacks-block-height)
  )
    (asserts! (is-invention-owner invention-id tx-sender) err-not-owner)
    (asserts! (get is-private invention) err-invalid-input)
    (asserts! (is-none (get revealed-height invention)) err-already-revealed)
    (asserts! (is-eq (get commitment-hash commitment) revelation-proof) err-invalid-proof)
    
    (map-set inventions invention-id
      (merge invention {
        is-private: false,
        revealed-height: (some current-height)
      })
    )
    
    (ok true)
  )
)

(define-public (add-co-inventor
  (invention-id uint)
  (co-inventor principal))
  (let (
    (invention (unwrap! (map-get? inventions invention-id) err-not-found))
    (current-co-inventors (get co-inventors invention))
  )
    (asserts! (is-invention-owner invention-id tx-sender) err-not-owner)
    (asserts! (< (len current-co-inventors) u10) err-invalid-input)
    
    (map-set inventions invention-id
      (merge invention {
        co-inventors: (unwrap! (as-max-len? (append current-co-inventors co-inventor) u10) err-invalid-input)
      })
    )
    
    (add-to-inventor-registry co-inventor invention-id)
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-invention (invention-id uint))
  (ok (map-get? inventions invention-id))
)

(define-read-only (get-invention-ownership (invention-id uint))
  (ok (map-get? invention-ownership invention-id))
)

(define-read-only (get-ownership-history (invention-id uint) (transfer-index uint))
  (ok (map-get? ownership-history { invention-id: invention-id, transfer-index: transfer-index }))
)

(define-read-only (get-license-info (invention-id uint))
  (ok (map-get? license-terms invention-id))
)

(define-read-only (get-amendment (invention-id uint) (amendment-index uint))
  (ok (map-get? amendments { invention-id: invention-id, amendment-index: amendment-index }))
)

(define-read-only (get-challenge (challenge-id uint))
  (ok (map-get? challenges challenge-id))
)

(define-read-only (get-invention-challenges (invention-id uint))
  (ok (map-get? invention-challenges invention-id))
)

(define-read-only (get-inventor-invention (inventor principal) (index uint))
  (ok (map-get? inventor-registry { inventor: inventor, index: index }))
)

(define-read-only (get-inventor-count (inventor principal))
  (ok (map-get? inventor-count inventor))
)

(define-read-only (get-category-invention (category (string-ascii 64)) (index uint))
  (ok (map-get? category-inventions { category: category, index: index }))
)

(define-read-only (get-category-count (category (string-ascii 64)))
  (ok (map-get? category-count category))
)

(define-read-only (get-total-inventions)
  (ok (var-get invention-counter))
)

(define-read-only (get-private-commitment (invention-id uint))
  (ok (map-get? private-invention-commitments invention-id))
)

(define-read-only (verify-invention-timestamp
  (invention-id uint)
  (claimed-height uint))
  (match (map-get? inventions invention-id)
    invention (ok (is-eq (get registration-height invention) claimed-height))
    err-not-found
  )
)

(define-read-only (check-prior-art
  (category (string-ascii 64))
  (before-height uint))
  (let (
    (total-in-category (default-to u0 (map-get? category-count category)))
  )
    (ok total-in-category)
  )
)

(define-read-only (is-invention-active (invention-id uint))
  (match (map-get? inventions invention-id)
    invention (ok (is-eq (get status invention) "active"))
    err-not-found
  )
)

(define-read-only (get-invention-owner (invention-id uint))
  (match (map-get? invention-ownership invention-id)
    ownership (ok (some (get current-owner ownership)))
    (ok none)
  )
)

;; title: patent-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-expired (err u204))
(define-constant err-invalid-tier (err u205))
(define-constant err-transfer-failed (err u206))

;; NFT Definition
(define-non-fungible-token access-pass uint)

;; Data Variables
(define-data-var pass-nonce uint u0)
(define-data-var base-uri (string-ascii 256) "ipfs://")

;; Membership Tiers
(define-constant tier-bronze u1)
(define-constant tier-silver u2)
(define-constant tier-gold u3)
(define-constant tier-platinum u4)

;; Data Maps
(define-map pass-metadata
    uint
    {
        owner: principal,
        tier: uint,
        issued-at: uint,
        expires-at: uint,
        transferable: bool,
        benefits-claimed: uint
    }
)

(define-map tier-benefits
    uint
    {
        name: (string-ascii 32),
        monthly-credits: uint,
        discount-percentage: uint,
        exclusive-access: bool
    }
)

(define-map user-passes
    principal
    (list 10 uint)
)

;; Initialize tier benefits
(map-set tier-benefits tier-bronze
    { name: "Bronze", monthly-credits: u10, discount-percentage: u5, exclusive-access: false }
)

(map-set tier-benefits tier-silver
    { name: "Silver", monthly-credits: u25, discount-percentage: u10, exclusive-access: false }
)

(map-set tier-benefits tier-gold
    { name: "Gold", monthly-credits: u50, discount-percentage: u15, exclusive-access: true }
)

(map-set tier-benefits tier-platinum
    { name: "Platinum", monthly-credits: u100, discount-percentage: u25, exclusive-access: true }
)

;; Private Functions
(define-private (is-valid-tier (tier uint))
    (and (>= tier tier-bronze) (<= tier tier-platinum))
)

;; Public Functions
(define-public (mint-pass (recipient principal) (tier uint) (duration uint) (transferable bool))
    (let
        (
            (pass-id (var-get pass-nonce))
            (user-pass-list (default-to (list) (map-get? user-passes recipient)))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-tier tier) err-invalid-tier)
        
        (try! (nft-mint? access-pass pass-id recipient))
        
        (map-set pass-metadata pass-id
            {
                owner: recipient,
                tier: tier,
                issued-at: stacks-block-height,
                expires-at: (+ stacks-block-height duration),
                transferable: transferable,
                benefits-claimed: u0
            }
        )
        
        (map-set user-passes recipient (unwrap-panic (as-max-len? (append user-pass-list pass-id) u10)))
        (var-set pass-nonce (+ pass-id u1))
        (ok pass-id)
    )
)

(define-public (transfer-pass (pass-id uint) (sender principal) (recipient principal))
    (let
        (
            (metadata (unwrap! (map-get? pass-metadata pass-id) err-not-found))
            (recipient-passes (default-to (list) (map-get? user-passes recipient)))
        )
        (asserts! (is-eq tx-sender sender) err-unauthorized)
        (asserts! (get transferable metadata) err-unauthorized)
        (asserts! (< stacks-block-height (get expires-at metadata)) err-expired)
        
        (try! (nft-transfer? access-pass pass-id sender recipient))
        
        (map-set pass-metadata pass-id (merge metadata { owner: recipient }))
        (map-set user-passes recipient (unwrap-panic (as-max-len? (append recipient-passes pass-id) u10)))
        (ok true)
    )
)

(define-public (upgrade-tier (pass-id uint) (new-tier uint))
    (let
        (
            (metadata (unwrap! (map-get? pass-metadata pass-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-valid-tier new-tier) err-invalid-tier)
        (asserts! (> new-tier (get tier metadata)) err-invalid-tier)
        
        (map-set pass-metadata pass-id (merge metadata { tier: new-tier }))
        (ok true)
    )
)

(define-public (extend-expiration (pass-id uint) (additional-blocks uint))
    (let
        (
            (metadata (unwrap! (map-get? pass-metadata pass-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set pass-metadata pass-id 
            (merge metadata { expires-at: (+ (get expires-at metadata) additional-blocks) })
        )
        (ok true)
    )
)

(define-public (claim-benefit (pass-id uint))
    (let
        (
            (metadata (unwrap! (map-get? pass-metadata pass-id) err-not-found))
            (pass-owner (unwrap! (nft-get-owner? access-pass pass-id) err-not-found))
        )
        (asserts! (is-eq tx-sender pass-owner) err-unauthorized)
        (asserts! (< stacks-block-height (get expires-at metadata)) err-expired)
        
        (map-set pass-metadata pass-id 
            (merge metadata { benefits-claimed: (+ (get benefits-claimed metadata) u1) })
        )
        (ok (get benefits-claimed metadata))
    )
)

;; Read-only Functions
(define-read-only (get-pass-metadata (pass-id uint))
    (map-get? pass-metadata pass-id)
)

(define-read-only (get-tier-benefits (tier uint))
    (map-get? tier-benefits tier)
)

(define-read-only (get-user-passes (user principal))
    (map-get? user-passes user)
)

(define-read-only (is-pass-active (pass-id uint))
    (match (map-get? pass-metadata pass-id)
        metadata (ok (< stacks-block-height (get expires-at metadata)))
        (err err-not-found)
    )
)

(define-read-only (get-pass-owner (pass-id uint))
    (ok (nft-get-owner? access-pass pass-id))
)

(define-read-only (get-last-token-id)
    (ok (var-get pass-nonce))
)

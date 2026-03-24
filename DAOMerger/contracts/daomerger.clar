;; DAOMerger - A decentralized DAO merger and consolidation protocol
;; Built on Stacks blockchain using Clarity language

;; =========================
;; DATA STORAGE
;; =========================

(define-map dao-registry
    { entity-id: uint }
    {
        governing-principal: principal,
        entity-name: (string-utf8 100),
        entity-charter: (string-utf8 500),
        governance-hash: (buff 32),
        formed-at-block: uint,
        merger-threshold: uint,
        consolidation-window-days: uint,
        merger-eligible: bool
    }
)

(define-map governance-allocations
    { entity-id: uint, delegate: principal }
    { governance-bps: uint }
)

(define-map merger-proposals
    { entity-id: uint, initiator: principal }
    {
        ratification-block: uint,
        merger-class: (string-utf8 20),
        pledge-amount: uint
    }
)

(define-data-var entity-counter uint u0)

;; =========================
;; ERRORS
;; =========================

(define-constant ERR-GOVERNOR-ONLY u1)
(define-constant ERR-ENTITY-EXISTS u2)
(define-constant ERR-ENTITY-NOT-FOUND u3)
(define-constant ERR-PARAM-MALFORMED u4)
(define-constant ERR-MERGER-INELIGIBLE u5)
(define-constant ERR-PLEDGE-FAILED u6)
(define-constant ERR-GOVERNANCE-BPS-CAP u7)
(define-constant ERR-THRESHOLD-ZERO u8)
(define-constant ERR-WINDOW-ZERO u9)
(define-constant ERR-ENTITY-ID-RANGE u10)
(define-constant ERR-DELEGATE-VOID u11)

;; =========================
;; READ-ONLY FUNCTIONS
;; =========================

(define-read-only (read-entity (entity-id uint))
    (match (map-get? dao-registry { entity-id: entity-id })
        entity (ok entity)
        (err ERR-ENTITY-NOT-FOUND)
    )
)

(define-read-only (read-merger-proposal (entity-id uint) (initiator principal))
    (match (map-get? merger-proposals { entity-id: entity-id, initiator: initiator })
        proposal (ok proposal)
        (err ERR-ENTITY-NOT-FOUND)
    )
)

(define-read-only (read-governance-allocation (entity-id uint) (delegate principal))
    (match (map-get? governance-allocations { entity-id: entity-id, delegate: delegate })
        alloc (ok alloc)
        (err ERR-ENTITY-NOT-FOUND)
    )
)

(define-read-only (merger-window-open (entity-id uint) (initiator principal))
    (match (map-get? merger-proposals { entity-id: entity-id, initiator: initiator })
        proposal (< block-height (get ratification-block proposal))
        false
    )
)

(define-read-only (registered-entities)
    (var-get entity-counter)
)

(define-read-only (entity-id-valid (entity-id uint))
    (and
        (>= entity-id u1)
        (<= entity-id (var-get entity-counter))
    )
)

;; =========================
;; PUBLIC FUNCTIONS
;; =========================

;; Register DAO
(define-public (register-dao-entity
    (entity-name (string-utf8 100))
    (entity-charter (string-utf8 500))
    (governance-hash (buff 32))
    (merger-threshold uint)
    (consolidation-window-days uint))

    (let ((entity-id (+ (var-get entity-counter) u1)))

        (asserts! (> merger-threshold u0) (err ERR-THRESHOLD-ZERO))
        (asserts! (> consolidation-window-days u0) (err ERR-WINDOW-ZERO))

        (map-set dao-registry
            { entity-id: entity-id }
            {
                governing-principal: tx-sender,
                entity-name: entity-name,
                entity-charter: entity-charter,
                governance-hash: governance-hash,
                formed-at-block: block-height,
                merger-threshold: merger-threshold,
                consolidation-window-days: consolidation-window-days,
                merger-eligible: true
            }
        )

        (map-set governance-allocations
            { entity-id: entity-id, delegate: tx-sender }
            { governance-bps: u10000 }
        )

        (var-set entity-counter entity-id)
        (ok entity-id)
    )
)

;; Assign governance
(define-public (assign-governance-allocation (entity-id uint) (delegate principal) (governance-bps uint))
    (begin
        (asserts! (entity-id-valid entity-id) (err ERR-ENTITY-ID-RANGE))
        (asserts! (not (is-eq delegate 'SP000000000000000000002Q6VF78)) (err ERR-DELEGATE-VOID))

        (let ((entity (unwrap! (map-get? dao-registry { entity-id: entity-id }) (err ERR-ENTITY-NOT-FOUND))))

            (asserts! (is-eq tx-sender (get governing-principal entity)) (err ERR-GOVERNOR-ONLY))
            (asserts! (<= governance-bps u10000) (err ERR-GOVERNANCE-BPS-CAP))

            (map-set governance-allocations
                { entity-id: entity-id, delegate: delegate }
                { governance-bps: governance-bps }
            )

            (ok true)
        )
    )
)

;; Initiate merger
(define-public (initiate-merger-proposal (entity-id uint) (merger-class (string-utf8 20)))
    (begin
        (asserts! (entity-id-valid entity-id) (err ERR-ENTITY-ID-RANGE))

        (let (
            (entity (unwrap! (map-get? dao-registry { entity-id: entity-id }) (err ERR-ENTITY-NOT-FOUND)))
            (threshold (get merger-threshold entity))
            (window (get consolidation-window-days entity))
            (eligible (get merger-eligible entity))
            (ratification-block (+ block-height (* window u144)))
        )

            (asserts! eligible (err ERR-MERGER-INELIGIBLE))

            (map-set merger-proposals
                { entity-id: entity-id, initiator: tx-sender }
                {
                    ratification-block: ratification-block,
                    merger-class: merger-class,
                    pledge-amount: threshold
                }
            )

            (unwrap! (stx-transfer? threshold tx-sender (get governing-principal entity)) (err ERR-PLEDGE-FAILED))

            (ok true)
        )
    )
)

;; Execute distribution (placeholder)
(define-public (execute-governance-distribution (entity-id uint) (distribution-amount uint))
    (begin
        (asserts! (entity-id-valid entity-id) (err ERR-ENTITY-ID-RANGE))

        (let ((entity (unwrap! (map-get? dao-registry { entity-id: entity-id }) (err ERR-ENTITY-NOT-FOUND))))

            (asserts! (is-eq tx-sender (get governing-principal entity)) (err ERR-GOVERNOR-ONLY))
            (ok true)
        )
    )
)

;; Amend charter
(define-public (amend-entity-charter
    (entity-id uint)
    (entity-name (string-utf8 100))
    (entity-charter (string-utf8 500))
    (merger-threshold uint)
    (consolidation-window-days uint)
    (merger-eligible bool))

    (begin
        (asserts! (entity-id-valid entity-id) (err ERR-ENTITY-ID-RANGE))
        (asserts! (> merger-threshold u0) (err ERR-THRESHOLD-ZERO))
        (asserts! (> consolidation-window-days u0) (err ERR-WINDOW-ZERO))

        (let ((entity (unwrap! (map-get? dao-registry { entity-id: entity-id }) (err ERR-ENTITY-NOT-FOUND))))

            (asserts! (is-eq tx-sender (get governing-principal entity)) (err ERR-GOVERNOR-ONLY))

            (map-set dao-registry
                { entity-id: entity-id }
                (merge entity {
                    entity-name: entity-name,
                    entity-charter: entity-charter,
                    merger-threshold: merger-threshold,
                    consolidation-window-days: consolidation-window-days,
                    merger-eligible: merger-eligible
                })
            )

            (ok true)
        )
    )
)

;; Transfer governance
(define-public (cede-governing-rights (entity-id uint) (successor principal))
    (begin
        (asserts! (entity-id-valid entity-id) (err ERR-ENTITY-ID-RANGE))
        (asserts! (not (is-eq successor 'SP000000000000000000002Q6VF78)) (err ERR-DELEGATE-VOID))

        (let ((entity (unwrap! (map-get? dao-registry { entity-id: entity-id }) (err ERR-ENTITY-NOT-FOUND))))

            (asserts! (is-eq tx-sender (get governing-principal entity)) (err ERR-GOVERNOR-ONLY))

            (map-set dao-registry
                { entity-id: entity-id }
                (merge entity { governing-principal: successor })
            )

            (ok true)
        )
    )
)

;; =========================
;; NEW FUNCTIONS
;; =========================

;; Cancel proposal
(define-public (cancel-merger-proposal (entity-id uint))
    (let ((proposal (unwrap!
        (map-get? merger-proposals { entity-id: entity-id, initiator: tx-sender })
        (err ERR-ENTITY-NOT-FOUND))))

        (asserts! (< block-height (get ratification-block proposal)) (err ERR-PARAM-MALFORMED))

        (map-delete merger-proposals { entity-id: entity-id, initiator: tx-sender })
        (ok true)
    )
)

;; Toggle eligibility
(define-public (set-merger-eligibility (entity-id uint) (eligible bool))
    (let ((entity (unwrap!
        (map-get? dao-registry { entity-id: entity-id })
        (err ERR-ENTITY-NOT-FOUND))))

        (asserts! (is-eq tx-sender (get governing-principal entity)) (err ERR-GOVERNOR-ONLY))

        (map-set dao-registry
            { entity-id: entity-id }
            (merge entity { merger-eligible: eligible })
        )

        (ok true)
    )
)

;; Reclaim pledge
(define-public (reclaim-pledge (entity-id uint))
    (let (
        (proposal (unwrap!
            (map-get? merger-proposals { entity-id: entity-id, initiator: tx-sender })
            (err ERR-ENTITY-NOT-FOUND)))
        (entity (unwrap!
            (map-get? dao-registry { entity-id: entity-id })
            (err ERR-ENTITY-NOT-FOUND)))
        (amount (get pledge-amount proposal))
        (governor (get governing-principal entity))
    )

        (asserts! (>= block-height (get ratification-block proposal)) (err ERR-PARAM-MALFORMED))

        (unwrap! (stx-transfer? amount governor tx-sender) (err ERR-PLEDGE-FAILED))

        (map-delete merger-proposals { entity-id: entity-id, initiator: tx-sender })

        (ok true)
    )
)
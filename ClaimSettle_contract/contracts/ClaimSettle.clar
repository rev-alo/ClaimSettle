;; title: ClaimSettle
;; version: 1.0.0
;; summary: A secure, automated escrow for insurance claims
;; description: Releases tokenized settlement funds instantly upon verified on-chain claim approval

;; traits
;;

;; token definitions
;; Using native STX for settlement funds

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CLAIM-NOT-FOUND (err u101))
(define-constant ERR-CLAIM-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-CLAIM-ALREADY-APPROVED (err u104))
(define-constant ERR-CLAIM-ALREADY-REJECTED (err u105))
(define-constant ERR-CLAIM-ALREADY-SETTLED (err u106))
(define-constant ERR-CLAIM-NOT-APPROVED (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-TRANSFER-FAILED (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Claim status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-APPROVED u1)
(define-constant STATUS-REJECTED u2)
(define-constant STATUS-SETTLED u3)

;; data vars
;;

;; Counter for claim IDs
(define-data-var claim-id-nonce uint u0)

;; data maps
;;

;; Claim data structure
(define-map claims
  { claim-id: uint }
  {
    claimant: principal,
    insurer: principal,
    amount: uint,
    status: uint,
    created-at: uint,
    approved-at: (optional uint),
    settled-at: (optional uint),
    description: (string-ascii 256)
  }
)

;; Track authorized approvers (e.g., oracles, verifiers)
(define-map authorized-approvers principal bool)

;; Escrow balances held for each claim
(define-map escrow-balances { claim-id: uint } uint)

;; public functions
;;

;; Initialize contract - set contract deployer as first approver
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-approvers CONTRACT-OWNER true))
  )
)

;; Add an authorized approver
(define-public (add-approver (approver principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-approvers approver true))
  )
)

;; Remove an authorized approver
(define-public (remove-approver (approver principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-delete authorized-approvers approver))
  )
)

;; Submit a new insurance claim
(define-public (submit-claim (insurer principal) (amount uint) (description (string-ascii 256)))
  (let
    (
      (new-claim-id (+ (var-get claim-id-nonce) u1))
      (claimant tx-sender)
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Create the claim
    (map-set claims
      { claim-id: new-claim-id }
      {
        claimant: claimant,
        insurer: insurer,
        amount: amount,
        status: STATUS-PENDING,
        created-at: stacks-block-height,
        approved-at: none,
        settled-at: none,
        description: description
      }
    )

    ;; Increment claim ID counter
    (var-set claim-id-nonce new-claim-id)

    (ok new-claim-id)
  )
)

;; Insurer deposits funds into escrow for a claim
(define-public (deposit-escrow (claim-id uint) (amount uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
      (current-balance (default-to u0 (map-get? escrow-balances { claim-id: claim-id })))
    )
    ;; Verify caller is the insurer
    (asserts! (is-eq tx-sender (get insurer claim)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Transfer STX from insurer to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update escrow balance
    (map-set escrow-balances { claim-id: claim-id } (+ current-balance amount))

    (ok true)
  )
)

;; Approve a claim (only authorized approvers)
(define-public (approve-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
      (current-status (get status claim))
    )
    ;; Verify caller is authorized
    (asserts! (default-to false (map-get? authorized-approvers tx-sender)) ERR-NOT-AUTHORIZED)

    ;; Verify claim is pending
    (asserts! (is-eq current-status STATUS-PENDING) ERR-CLAIM-ALREADY-APPROVED)

    ;; Update claim status to approved
    (map-set claims
      { claim-id: claim-id }
      (merge claim {
        status: STATUS-APPROVED,
        approved-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Reject a claim (only authorized approvers)
(define-public (reject-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
      (current-status (get status claim))
      (escrow-balance (default-to u0 (map-get? escrow-balances { claim-id: claim-id })))
    )
    ;; Verify caller is authorized
    (asserts! (default-to false (map-get? authorized-approvers tx-sender)) ERR-NOT-AUTHORIZED)

    ;; Verify claim is pending
    (asserts! (is-eq current-status STATUS-PENDING) ERR-CLAIM-ALREADY-REJECTED)

    ;; Update claim status to rejected
    (map-set claims
      { claim-id: claim-id }
      (merge claim { status: STATUS-REJECTED })
    )

    ;; Return escrowed funds to insurer if any
    (if (> escrow-balance u0)
      (begin
        (try! (as-contract (stx-transfer? escrow-balance tx-sender (get insurer claim))))
        (map-delete escrow-balances { claim-id: claim-id })
        (ok true)
      )
      (ok true)
    )
  )
)

;; Settle an approved claim - release funds to claimant
(define-public (settle-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
      (current-status (get status claim))
      (escrow-balance (default-to u0 (map-get? escrow-balances { claim-id: claim-id })))
      (claim-amount (get amount claim))
    )
    ;; Verify claim is approved
    (asserts! (is-eq current-status STATUS-APPROVED) ERR-CLAIM-NOT-APPROVED)

    ;; Verify sufficient escrow balance
    (asserts! (>= escrow-balance claim-amount) ERR-INSUFFICIENT-FUNDS)

    ;; Transfer funds from escrow to claimant
    (try! (as-contract (stx-transfer? claim-amount tx-sender (get claimant claim))))

    ;; Update escrow balance
    (map-set escrow-balances { claim-id: claim-id } (- escrow-balance claim-amount))

    ;; Update claim status to settled
    (map-set claims
      { claim-id: claim-id }
      (merge claim {
        status: STATUS-SETTLED,
        settled-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Withdraw excess escrow funds (insurer only)
(define-public (withdraw-excess-escrow (claim-id uint) (amount uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
      (current-balance (default-to u0 (map-get? escrow-balances { claim-id: claim-id })))
      (current-status (get status claim))
    )
    ;; Verify caller is the insurer
    (asserts! (is-eq tx-sender (get insurer claim)) ERR-NOT-AUTHORIZED)

    ;; Verify sufficient balance
    (asserts! (<= amount current-balance) ERR-INSUFFICIENT-FUNDS)

    ;; If claim is approved or settled, ensure minimum amount remains
    (if (or (is-eq current-status STATUS-APPROVED) (is-eq current-status STATUS-SETTLED))
      (asserts! (>= (- current-balance amount) (get amount claim)) ERR-INSUFFICIENT-FUNDS)
      true
    )

    ;; Transfer funds back to insurer
    (try! (as-contract (stx-transfer? amount tx-sender (get insurer claim))))

    ;; Update escrow balance
    (map-set escrow-balances { claim-id: claim-id } (- current-balance amount))

    (ok true)
  )
)

;; read only functions
;;

;; Get claim details
(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

;; Get escrow balance for a claim
(define-read-only (get-escrow-balance (claim-id uint))
  (ok (default-to u0 (map-get? escrow-balances { claim-id: claim-id })))
)

;; Check if address is authorized approver
(define-read-only (is-authorized-approver (approver principal))
  (default-to false (map-get? authorized-approvers approver))
)

;; Get current claim ID nonce
(define-read-only (get-claim-nonce)
  (ok (var-get claim-id-nonce))
)

;; Get claim status as string
(define-read-only (get-claim-status-string (status uint))
  (if (is-eq status STATUS-PENDING)
    (ok "PENDING")
    (if (is-eq status STATUS-APPROVED)
      (ok "APPROVED")
      (if (is-eq status STATUS-REJECTED)
        (ok "REJECTED")
        (if (is-eq status STATUS-SETTLED)
          (ok "SETTLED")
          (ok "UNKNOWN")
        )
      )
    )
  )
)

;; private functions
;;

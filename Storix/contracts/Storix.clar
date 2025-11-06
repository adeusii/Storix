;; Storix - A Secure Asset Storage Smart Contract
;; This contract manages user vaults with secure storage and retrieval operations

;; Constants
(define-constant vault-master tx-sender)
(define-constant err-master-only (err u100))
(define-constant err-insufficient-funds (err u101))
(define-constant err-invalid-value (err u102))
(define-constant err-vault-missing (err u103))
(define-constant err-operation-failed (err u104))
(define-constant err-duplicate-vault (err u105))
(define-constant err-access-denied (err u106))

;; Data Variables
(define-data-var vault-count uint u0)
(define-data-var cumulative-stored uint u0)
(define-data-var system-locked bool false)

;; Data Maps
(define-map vaults 
    principal 
    {
        holdings: uint,
        lifetime-stored: uint,
        lifetime-retrieved: uint,
        opened-at: uint,
        last-accessed: uint
    }
)

(define-map vault-details
    principal
    {
        label: (string-ascii 50),
        notes: (string-ascii 200)
    }
)

;; Read-only functions
(define-read-only (get-vault (owner principal))
    (map-get? vaults owner)
)

(define-read-only (get-vault-holdings (owner principal))
    (match (map-get? vaults owner)
        vault (ok (get holdings vault))
        (err err-vault-missing)
    )
)

(define-read-only (get-vault-details (owner principal))
    (map-get? vault-details owner)
)

(define-read-only (get-vault-count)
    (ok (var-get vault-count))
)

(define-read-only (get-cumulative-stored)
    (ok (var-get cumulative-stored))
)

(define-read-only (is-system-locked)
    (ok (var-get system-locked))
)

(define-read-only (get-vault-master)
    (ok vault-master)
)

;; Private functions
(define-private (vault-is-active (owner principal))
    (is-some (map-get? vaults owner))
)

;; Public functions
(define-public (open-vault (label (string-ascii 50)) (notes (string-ascii 200)))
    (let
        (
            (opener tx-sender)
            (current-height stacks-block-height)
        )
        (asserts! (not (var-get system-locked)) err-access-denied)
        (asserts! (not (vault-is-active opener)) err-duplicate-vault)
        
        (map-set vaults opener {
            holdings: u0,
            lifetime-stored: u0,
            lifetime-retrieved: u0,
            opened-at: current-height,
            last-accessed: current-height
        })
        
        (map-set vault-details opener {
            label: label,
            notes: notes
        })
        
        (var-set vault-count (+ (var-get vault-count) u1))
        (ok true)
    )
)

(define-public (store-assets (value uint))
    (let
        (
            (storer tx-sender)
            (current-height stacks-block-height)
            (vault-info (unwrap! (map-get? vaults storer) err-vault-missing))
        )
        (asserts! (not (var-get system-locked)) err-access-denied)
        (asserts! (> value u0) err-invalid-value)
        
        ;; Transfer STX from storer to contract
        (try! (stx-transfer? value storer (as-contract tx-sender)))
        
        ;; Update vault info
        (map-set vaults storer {
            holdings: (+ (get holdings vault-info) value),
            lifetime-stored: (+ (get lifetime-stored vault-info) value),
            lifetime-retrieved: (get lifetime-retrieved vault-info),
            opened-at: (get opened-at vault-info),
            last-accessed: current-height
        })
        
        (var-set cumulative-stored (+ (var-get cumulative-stored) value))
        (ok value)
    )
)

(define-public (retrieve-assets (value uint))
    (let
        (
            (retriever tx-sender)
            (current-height stacks-block-height)
            (vault-info (unwrap! (map-get? vaults retriever) err-vault-missing))
            (available-holdings (get holdings vault-info))
        )
        (asserts! (not (var-get system-locked)) err-access-denied)
        (asserts! (> value u0) err-invalid-value)
        (asserts! (>= available-holdings value) err-insufficient-funds)
        
        ;; Transfer STX from contract to retriever
        (try! (as-contract (stx-transfer? value tx-sender retriever)))
        
        ;; Update vault info
        (map-set vaults retriever {
            holdings: (- available-holdings value),
            lifetime-stored: (get lifetime-stored vault-info),
            lifetime-retrieved: (+ (get lifetime-retrieved vault-info) value),
            opened-at: (get opened-at vault-info),
            last-accessed: current-height
        })
        
        (ok value)
    )
)

(define-public (update-vault-details (label (string-ascii 50)) (notes (string-ascii 200)))
    (let
        (
            (updater tx-sender)
        )
        (asserts! (vault-is-active updater) err-vault-missing)
        
        (map-set vault-details updater {
            label: label,
            notes: notes
        })
        
        (ok true)
    )
)

;; Admin functions
(define-public (toggle-system-lock)
    (begin
        (asserts! (is-eq tx-sender vault-master) err-master-only)
        (var-set system-locked (not (var-get system-locked)))
        (ok (var-get system-locked))
    )
)

(define-public (master-withdrawal (value uint) (destination principal))
    (begin
        (asserts! (is-eq tx-sender vault-master) err-master-only)
        (asserts! (> value u0) err-invalid-value)
        (try! (as-contract (stx-transfer? value tx-sender destination)))
        (ok value)
    )
)
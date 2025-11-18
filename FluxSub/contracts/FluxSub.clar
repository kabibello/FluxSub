;; FluxSub - Subscription Management Smart Contract
;; A decentralized subscription service platform on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-expired (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-duration (err u106))
(define-constant err-inactive (err u107))

;; Data Variables
(define-data-var platform-fee uint u250) ;; 2.5% fee (basis points)
(define-data-var subscription-counter uint u0)

;; Data Maps
(define-map subscriptions
    uint
    {
        provider: principal,
        subscriber: principal,
        amount: uint,
        start-block: uint,
        end-block: uint,
        duration: uint,
        auto-renew: bool,
        active: bool
    }
)

(define-map provider-plans
    principal
    {
        monthly-price: uint,
        yearly-price: uint,
        plan-name: (string-ascii 50),
        max-subscribers: uint,
        active: bool
    }
)

(define-map subscriber-count
    principal
    uint
)

(define-map user-subscriptions
    {user: principal, provider: principal}
    uint
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee)) u10000)
)

;; Read-Only Functions
(define-read-only (get-subscription (subscription-id uint))
    (map-get? subscriptions subscription-id)
)

(define-read-only (get-provider-plan (provider principal))
    (map-get? provider-plans provider)
)

(define-read-only (get-subscriber-count (provider principal))
    (default-to u0 (map-get? subscriber-count provider))
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee))
)

(define-read-only (get-user-subscription (user principal) (provider principal))
    (map-get? user-subscriptions {user: user, provider: provider})
)

(define-read-only (is-subscription-active (subscription-id uint))
    (match (map-get? subscriptions subscription-id)
        subscription
            (and 
                (get active subscription)
                (>= stacks-block-height (get start-block subscription))
                (<= stacks-block-height (get end-block subscription))
            )
        false
    )
)

;; Public Functions

;; Create a provider plan
(define-public (create-provider-plan 
    (monthly-price uint)
    (yearly-price uint)
    (plan-name (string-ascii 50))
    (max-subscribers uint))
    (begin
        (asserts! (is-none (map-get? provider-plans tx-sender)) err-already-exists)
        (asserts! (> monthly-price u0) err-invalid-duration)
        (ok (map-set provider-plans tx-sender {
            monthly-price: monthly-price,
            yearly-price: yearly-price,
            plan-name: plan-name,
            max-subscribers: max-subscribers,
            active: true
        }))
    )
)

;; Update provider plan
(define-public (update-provider-plan
    (monthly-price uint)
    (yearly-price uint)
    (plan-name (string-ascii 50))
    (max-subscribers uint)
    (active bool))
    (begin
        (asserts! (is-some (map-get? provider-plans tx-sender)) err-not-found)
        (ok (map-set provider-plans tx-sender {
            monthly-price: monthly-price,
            yearly-price: yearly-price,
            plan-name: plan-name,
            max-subscribers: max-subscribers,
            active: active
        }))
    )
)

;; Subscribe to a provider
(define-public (subscribe (provider principal) (duration uint) (auto-renew bool))
    (let
        (
            (plan (unwrap! (map-get? provider-plans provider) err-not-found))
            (price (if (is-eq duration u12) (get yearly-price plan) (get monthly-price plan)))
            (fee (calculate-platform-fee price))
            (provider-payment (- price fee))
            (subscription-id (+ (var-get subscription-counter) u1))
            (current-subscribers (get-subscriber-count provider))
            (end-block (+ stacks-block-height (* duration u1440))) ;; Approximate blocks per month (144 blocks/day * 10 days approx 1 month)
        )
        (asserts! (get active plan) err-inactive)
        (asserts! (< current-subscribers (get max-subscribers plan)) err-unauthorized)
        (asserts! (or (is-eq duration u1) (is-eq duration u12)) err-invalid-duration)
        
        ;; Transfer payment
        (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
        (try! (as-contract (stx-transfer? provider-payment tx-sender provider)))
        (try! (as-contract (stx-transfer? fee tx-sender contract-owner)))
        
        ;; Create subscription
        (map-set subscriptions subscription-id {
            provider: provider,
            subscriber: tx-sender,
            amount: price,
            start-block: stacks-block-height,
            end-block: end-block,
            duration: duration,
            auto-renew: auto-renew,
            active: true
        })
        
        ;; Update mappings
        (map-set user-subscriptions {user: tx-sender, provider: provider} subscription-id)
        (map-set subscriber-count provider (+ current-subscribers u1))
        (var-set subscription-counter subscription-id)
        
        (ok subscription-id)
    )
)

;; Renew subscription
(define-public (renew-subscription (subscription-id uint))
    (let
        (
            (subscription (unwrap! (map-get? subscriptions subscription-id) err-not-found))
            (plan (unwrap! (map-get? provider-plans (get provider subscription)) err-not-found))
            (duration (get duration subscription))
            (price (if (is-eq duration u12) (get yearly-price plan) (get monthly-price plan)))
            (fee (calculate-platform-fee price))
            (provider-payment (- price fee))
            (new-end-block (+ (get end-block subscription) (* duration u144)))
        )
        (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
        (asserts! (get active subscription) err-inactive)
        
        ;; Transfer payment
        (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
        (try! (as-contract (stx-transfer? provider-payment tx-sender (get provider subscription))))
        (try! (as-contract (stx-transfer? fee tx-sender contract-owner)))
        
        ;; Update subscription
        (ok (map-set subscriptions subscription-id
            (merge subscription {end-block: new-end-block})
        ))
    )
)

;; Cancel subscription
(define-public (cancel-subscription (subscription-id uint))
    (let
        (
            (subscription (unwrap! (map-get? subscriptions subscription-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get subscriber subscription)) err-unauthorized)
        (asserts! (get active subscription) err-inactive)
        
        (ok (map-set subscriptions subscription-id
            (merge subscription {active: false, auto-renew: false})
        ))
    )
)

;; Update platform fee (owner only)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set platform-fee new-fee))
    )
)
;; title: DevScore
;; version: 1.0.0
;; summary: Developer reputation oracle for smart contract creators
;; description: Tracks deployment history, security audits passed, and bug bounty responses with verification layers

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DEVELOPER-NOT-FOUND (err u101))
(define-constant ERR-DEVELOPER-EXISTS (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-VERIFIER-NOT-FOUND (err u104))
(define-constant ERR-VERIFIER-EXISTS (err u105))
(define-constant ERR-ALREADY-VERIFIED (err u106))
(define-constant ERR-INVALID-AUDIT-STATUS (err u107))
(define-constant ERR-DEPLOYMENT-NOT-FOUND (err u108))
(define-constant ERR-AUDIT-NOT-FOUND (err u109))
(define-constant ERR-BOUNTY-NOT-FOUND (err u110))

;; Audit status constants
(define-constant AUDIT-STATUS-PENDING u0)
(define-constant AUDIT-STATUS-PASSED u1)
(define-constant AUDIT-STATUS-FAILED u2)

;; Bounty response status constants
(define-constant BOUNTY-STATUS-REPORTED u0)
(define-constant BOUNTY-STATUS-ACKNOWLEDGED u1)
(define-constant BOUNTY-STATUS-FIXED u2)
(define-constant BOUNTY-STATUS-REWARDED u3)

;; Score weights
(define-constant DEPLOYMENT-WEIGHT u10)
(define-constant AUDIT-PASSED-WEIGHT u50)
(define-constant BOUNTY-FIXED-WEIGHT u30)
(define-constant BOUNTY-REWARDED-BONUS u20)

;; data vars
(define-data-var developer-count uint u0)
(define-data-var deployment-count uint u0)
(define-data-var audit-count uint u0)
(define-data-var bounty-count uint u0)

;; data maps

;; Developer profile
(define-map developers
    principal
    {
        registered-at: uint,
        total-deployments: uint,
        total-audits-passed: uint,
        total-audits-failed: uint,
        total-bounties-fixed: uint,
        total-bounties-rewarded: uint,
        reputation-score: uint,
        is-active: bool
    }
)

;; Authorized verifiers (auditors, bounty platforms)
(define-map verifiers
    principal
    {
        name: (string-ascii 64),
        verifier-type: (string-ascii 32),
        added-at: uint,
        total-verifications: uint,
        is-active: bool
    }
)

;; Contract deployments by developer
(define-map deployments
    uint
    {
        developer: principal,
        contract-name: (string-ascii 128),
        deployed-at: uint,
        verified-by: (optional principal),
        is-verified: bool
    }
)

;; Developer to deployment IDs mapping
(define-map developer-deployments
    { developer: principal, index: uint }
    uint
)

;; Security audits
(define-map audits
    uint
    {
        developer: principal,
        deployment-id: uint,
        auditor: principal,
        audit-date: uint,
        status: uint,
        report-hash: (buff 32),
        verified: bool
    }
)

;; Bug bounty responses
(define-map bounties
    uint
    {
        developer: principal,
        deployment-id: uint,
        reporter: principal,
        reported-at: uint,
        severity: uint,
        status: uint,
        response-time: uint,
        reward-amount: uint,
        verified-by: (optional principal)
    }
)

;; public functions

;; Register a new developer
(define-public (register-developer)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? developers caller)) ERR-DEVELOPER-EXISTS)
        (map-set developers caller {
            registered-at: stacks-block-height,
            total-deployments: u0,
            total-audits-passed: u0,
            total-audits-failed: u0,
            total-bounties-fixed: u0,
            total-bounties-rewarded: u0,
            reputation-score: u0,
            is-active: true
        })
        (var-set developer-count (+ (var-get developer-count) u1))
        (ok true)
    )
)

;; Add a verifier (only contract owner)
(define-public (add-verifier (verifier principal) (name (string-ascii 64)) (verifier-type (string-ascii 32)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? verifiers verifier)) ERR-VERIFIER-EXISTS)
        (map-set verifiers verifier {
            name: name,
            verifier-type: verifier-type,
            added-at: stacks-block-height,
            total-verifications: u0,
            is-active: true
        })
        (ok true)
    )
)

;; Remove a verifier (only contract owner)
(define-public (remove-verifier (verifier principal))
    (let
        (
            (verifier-data (unwrap! (map-get? verifiers verifier) ERR-VERIFIER-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set verifiers verifier (merge verifier-data { is-active: false }))
        (ok true)
    )
)

;; Record a contract deployment
(define-public (record-deployment (contract-name (string-ascii 128)))
    (let
        (
            (caller tx-sender)
            (dev-data (unwrap! (map-get? developers caller) ERR-DEVELOPER-NOT-FOUND))
            (new-deployment-id (+ (var-get deployment-count) u1))
            (new-total-deployments (+ (get total-deployments dev-data) u1))
        )
        (map-set deployments new-deployment-id {
            developer: caller,
            contract-name: contract-name,
            deployed-at: stacks-block-height,
            verified-by: none,
            is-verified: false
        })
        (map-set developer-deployments
            { developer: caller, index: new-total-deployments }
            new-deployment-id
        )
        (map-set developers caller (merge dev-data {
            total-deployments: new-total-deployments,
            reputation-score: (+ (get reputation-score dev-data) DEPLOYMENT-WEIGHT)
        }))
        (var-set deployment-count new-deployment-id)
        (ok new-deployment-id)
    )
)

;; Verify a deployment (only authorized verifiers)
(define-public (verify-deployment (deployment-id uint))
    (let
        (
            (caller tx-sender)
            (verifier-data (unwrap! (map-get? verifiers caller) ERR-VERIFIER-NOT-FOUND))
            (deployment-data (unwrap! (map-get? deployments deployment-id) ERR-DEPLOYMENT-NOT-FOUND))
        )
        (asserts! (get is-active verifier-data) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-verified deployment-data)) ERR-ALREADY-VERIFIED)
        (map-set deployments deployment-id (merge deployment-data {
            verified-by: (some caller),
            is-verified: true
        }))
        (map-set verifiers caller (merge verifier-data {
            total-verifications: (+ (get total-verifications verifier-data) u1)
        }))
        (ok true)
    )
)

;; Record a security audit
(define-public (record-audit (deployment-id uint) (developer principal) (status uint) (report-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (verifier-data (unwrap! (map-get? verifiers caller) ERR-VERIFIER-NOT-FOUND))
            (dev-data (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
            (deployment-data (unwrap! (map-get? deployments deployment-id) ERR-DEPLOYMENT-NOT-FOUND))
            (new-audit-id (+ (var-get audit-count) u1))
        )
        (asserts! (get is-active verifier-data) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get developer deployment-data) developer) ERR-NOT-AUTHORIZED)
        (asserts! (or (is-eq status AUDIT-STATUS-PASSED) (is-eq status AUDIT-STATUS-FAILED)) ERR-INVALID-AUDIT-STATUS)

        (map-set audits new-audit-id {
            developer: developer,
            deployment-id: deployment-id,
            auditor: caller,
            audit-date: stacks-block-height,
            status: status,
            report-hash: report-hash,
            verified: true
        })

        ;; Update developer stats based on audit result
        (if (is-eq status AUDIT-STATUS-PASSED)
            (map-set developers developer (merge dev-data {
                total-audits-passed: (+ (get total-audits-passed dev-data) u1),
                reputation-score: (+ (get reputation-score dev-data) AUDIT-PASSED-WEIGHT)
            }))
            (map-set developers developer (merge dev-data {
                total-audits-failed: (+ (get total-audits-failed dev-data) u1)
            }))
        )

        (map-set verifiers caller (merge verifier-data {
            total-verifications: (+ (get total-verifications verifier-data) u1)
        }))
        (var-set audit-count new-audit-id)
        (ok new-audit-id)
    )
)

;; Record a bug bounty report
(define-public (record-bounty-report (deployment-id uint) (developer principal) (severity uint))
    (let
        (
            (caller tx-sender)
            (dev-data (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
            (deployment-data (unwrap! (map-get? deployments deployment-id) ERR-DEPLOYMENT-NOT-FOUND))
            (new-bounty-id (+ (var-get bounty-count) u1))
        )
        (asserts! (is-eq (get developer deployment-data) developer) ERR-NOT-AUTHORIZED)

        (map-set bounties new-bounty-id {
            developer: developer,
            deployment-id: deployment-id,
            reporter: caller,
            reported-at: stacks-block-height,
            severity: severity,
            status: BOUNTY-STATUS-REPORTED,
            response-time: u0,
            reward-amount: u0,
            verified-by: none
        })
        (var-set bounty-count new-bounty-id)
        (ok new-bounty-id)
    )
)

;; Acknowledge a bounty report (developer action)
(define-public (acknowledge-bounty (bounty-id uint))
    (let
        (
            (caller tx-sender)
            (bounty-data (unwrap! (map-get? bounties bounty-id) ERR-BOUNTY-NOT-FOUND))
        )
        (asserts! (is-eq (get developer bounty-data) caller) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status bounty-data) BOUNTY-STATUS-REPORTED) ERR-ALREADY-VERIFIED)

        (map-set bounties bounty-id (merge bounty-data {
            status: BOUNTY-STATUS-ACKNOWLEDGED,
            response-time: (- stacks-block-height (get reported-at bounty-data))
        }))
        (ok true)
    )
)

;; Mark bounty as fixed (developer action)
(define-public (mark-bounty-fixed (bounty-id uint))
    (let
        (
            (caller tx-sender)
            (bounty-data (unwrap! (map-get? bounties bounty-id) ERR-BOUNTY-NOT-FOUND))
            (dev-data (unwrap! (map-get? developers caller) ERR-DEVELOPER-NOT-FOUND))
        )
        (asserts! (is-eq (get developer bounty-data) caller) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status bounty-data) BOUNTY-STATUS-ACKNOWLEDGED) ERR-INVALID-AUDIT-STATUS)

        (map-set bounties bounty-id (merge bounty-data {
            status: BOUNTY-STATUS-FIXED
        }))
        (map-set developers caller (merge dev-data {
            total-bounties-fixed: (+ (get total-bounties-fixed dev-data) u1),
            reputation-score: (+ (get reputation-score dev-data) BOUNTY-FIXED-WEIGHT)
        }))
        (ok true)
    )
)

;; Verify and reward bounty (only authorized verifiers)
(define-public (verify-and-reward-bounty (bounty-id uint) (reward-amount uint))
    (let
        (
            (caller tx-sender)
            (verifier-data (unwrap! (map-get? verifiers caller) ERR-VERIFIER-NOT-FOUND))
            (bounty-data (unwrap! (map-get? bounties bounty-id) ERR-BOUNTY-NOT-FOUND))
            (dev-data (unwrap! (map-get? developers (get developer bounty-data)) ERR-DEVELOPER-NOT-FOUND))
        )
        (asserts! (get is-active verifier-data) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status bounty-data) BOUNTY-STATUS-FIXED) ERR-INVALID-AUDIT-STATUS)

        (map-set bounties bounty-id (merge bounty-data {
            status: BOUNTY-STATUS-REWARDED,
            reward-amount: reward-amount,
            verified-by: (some caller)
        }))
        (map-set developers (get developer bounty-data) (merge dev-data {
            total-bounties-rewarded: (+ (get total-bounties-rewarded dev-data) u1),
            reputation-score: (+ (get reputation-score dev-data) BOUNTY-REWARDED-BONUS)
        }))
        (map-set verifiers caller (merge verifier-data {
            total-verifications: (+ (get total-verifications verifier-data) u1)
        }))
        (ok true)
    )
)

;; Deactivate developer account (self or owner)
(define-public (deactivate-developer (developer principal))
    (let
        (
            (dev-data (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
        )
        (asserts! (or (is-eq tx-sender developer) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        (map-set developers developer (merge dev-data { is-active: false }))
        (ok true)
    )
)

;; Reactivate developer account (only owner)
(define-public (reactivate-developer (developer principal))
    (let
        (
            (dev-data (unwrap! (map-get? developers developer) ERR-DEVELOPER-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set developers developer (merge dev-data { is-active: true }))
        (ok true)
    )
)

;; read only functions

;; Get developer profile
(define-read-only (get-developer (developer principal))
    (map-get? developers developer)
)

;; Get developer reputation score
(define-read-only (get-reputation-score (developer principal))
    (match (map-get? developers developer)
        dev-data (ok (get reputation-score dev-data))
        ERR-DEVELOPER-NOT-FOUND
    )
)

;; Get verifier info
(define-read-only (get-verifier (verifier principal))
    (map-get? verifiers verifier)
)

;; Get deployment details
(define-read-only (get-deployment (deployment-id uint))
    (map-get? deployments deployment-id)
)

;; Get developer deployment by index
(define-read-only (get-developer-deployment (developer principal) (index uint))
    (match (map-get? developer-deployments { developer: developer, index: index })
        deployment-id (map-get? deployments deployment-id)
        none
    )
)

;; Get audit details
(define-read-only (get-audit (audit-id uint))
    (map-get? audits audit-id)
)

;; Get bounty details
(define-read-only (get-bounty (bounty-id uint))
    (map-get? bounties bounty-id)
)

;; Get total developer count
(define-read-only (get-developer-count)
    (var-get developer-count)
)

;; Get total deployment count
(define-read-only (get-deployment-count)
    (var-get deployment-count)
)

;; Get total audit count
(define-read-only (get-audit-count)
    (var-get audit-count)
)

;; Get total bounty count
(define-read-only (get-bounty-count)
    (var-get bounty-count)
)

;; Check if address is a developer
(define-read-only (is-developer (address principal))
    (is-some (map-get? developers address))
)

;; Check if address is an active verifier
(define-read-only (is-active-verifier (address principal))
    (match (map-get? verifiers address)
        verifier-data (get is-active verifier-data)
        false
    )
)

;; Calculate developer trust level based on reputation score
(define-read-only (get-trust-level (developer principal))
    (match (map-get? developers developer)
        dev-data
            (let
                (
                    (score (get reputation-score dev-data))
                )
                (if (>= score u500)
                    (ok "ELITE")
                    (if (>= score u300)
                        (ok "EXPERT")
                        (if (>= score u150)
                            (ok "TRUSTED")
                            (if (>= score u50)
                                (ok "VERIFIED")
                                (ok "NEWCOMER")
                            )
                        )
                    )
                )
            )
        ERR-DEVELOPER-NOT-FOUND
    )
)

;; Get comprehensive developer stats
(define-read-only (get-developer-stats (developer principal))
    (match (map-get? developers developer)
        dev-data (ok {
            deployments: (get total-deployments dev-data),
            audits-passed: (get total-audits-passed dev-data),
            audits-failed: (get total-audits-failed dev-data),
            bounties-fixed: (get total-bounties-fixed dev-data),
            bounties-rewarded: (get total-bounties-rewarded dev-data),
            reputation-score: (get reputation-score dev-data),
            is-active: (get is-active dev-data)
        })
        ERR-DEVELOPER-NOT-FOUND
    )
)

;; private functions
;;

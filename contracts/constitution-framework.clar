;; Constitution Drafting DAO
;; A decentralized system for collaborative governance framework creation
;;
;; This contract enables communities to propose, draft, amend, and ratify
;; constitutional articles through democratic voting mechanisms.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-voting-ended (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-insufficient-quorum (err u107))
(define-constant err-already-exists (err u108))
(define-constant err-invalid-parameters (err u109))
(define-constant err-not-member (err u110))
(define-constant err-amendment-failed (err u111))

;; Article status types
(define-constant status-draft u1)
(define-constant status-voting u2)
(define-constant status-ratified u3)
(define-constant status-rejected u4)
(define-constant status-amended u5)

;; Voting thresholds
(define-constant quorum-percentage u51)
(define-constant super-majority u67)
(define-constant voting-duration u1440) ;; blocks (~10 days)

;; Data Variables
(define-data-var article-nonce uint u0)
(define-data-var amendment-nonce uint u0)
(define-data-var member-count uint u0)
(define-data-var total-ratified-articles uint u0)
(define-data-var constitution-locked bool false)
(define-data-var minimum-reputation uint u10)

;; Data Maps

;; Member registry with reputation scores
(define-map members
  principal
  {
    joined-at: uint,
    reputation: uint,
    articles-proposed: uint,
    votes-cast: uint,
    is-active: bool
  }
)

;; Constitutional articles
(define-map articles
  uint
  {
    title: (string-ascii 120),
    content: (string-utf8 1000),
    proposer: principal,
    category: (string-ascii 50),
    created-at: uint,
    status: uint,
    vote-start: uint,
    vote-end: uint,
    votes-for: uint,
    votes-against: uint,
    votes-abstain: uint,
    total-voters: uint,
    parent-article: (optional uint),
    amendment-count: uint
  }
)

;; Vote records
(define-map vote-records
  { article-id: uint, voter: principal }
  {
    vote-type: uint, ;; 1=for, 2=against, 3=abstain
    voting-power: uint,
    timestamp: uint
  }
)

;; Amendment proposals
(define-map amendments
  uint
  {
    article-id: uint,
    proposer: principal,
    original-content: (string-utf8 1000),
    proposed-content: (string-utf8 1000),
    rationale: (string-utf8 500),
    created-at: uint,
    status: uint
  }
)

;; Delegation system
(define-map delegations
  { delegator: principal, article-id: uint }
  {
    delegate: principal,
    delegated-at: uint
  }
)

;; Article categories tracking
(define-map category-counts
  (string-ascii 50)
  uint
)

;; Member voting history
(define-map member-participation
  { member: principal, article-id: uint }
  bool
)

;; Read-only functions

(define-read-only (get-article (article-id uint))
  (map-get? articles article-id)
)

(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-vote-record (article-id uint) (voter principal))
  (map-get? vote-records { article-id: article-id, voter: voter })
)

(define-read-only (get-amendment (amendment-id uint))
  (map-get? amendments amendment-id)
)

(define-read-only (get-delegation (delegator principal) (article-id uint))
  (map-get? delegations { delegator: delegator, article-id: article-id })
)

(define-read-only (get-article-nonce)
  (ok (var-get article-nonce))
)

(define-read-only (get-member-count)
  (ok (var-get member-count))
)

(define-read-only (get-total-ratified-articles)
  (ok (var-get total-ratified-articles))
)

(define-read-only (is-constitution-locked)
  (ok (var-get constitution-locked))
)

(define-read-only (calculate-voting-power (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) (err u0)))
      (base-power u1)
      (reputation-bonus (/ (get reputation member-data) u10))
    )
    (ok (+ base-power reputation-bonus))
  )
)

(define-read-only (check-quorum-met (article-id uint))
  (let
    (
      (article-data (unwrap! (map-get? articles article-id) (err u0)))
      (total-votes (get total-voters article-data))
      (required-votes (/ (* (var-get member-count) quorum-percentage) u100))
    )
    (ok (>= total-votes required-votes))
  )
)

(define-read-only (get-vote-result (article-id uint))
  (let
    (
      (article-data (unwrap! (map-get? articles article-id) err-not-found))
      (votes-for (get votes-for article-data))
      (votes-against (get votes-against article-data))
      (total-votes (+ votes-for votes-against))
    )
    (if (> total-votes u0)
      (ok (/ (* votes-for u100) total-votes))
      (ok u0)
    )
  )
)

;; Public functions

(define-public (register-member)
  (let
    (
      (existing-member (map-get? members tx-sender))
    )
    (asserts! (is-none existing-member) err-already-exists)
    (map-set members tx-sender {
      joined-at: stacks-block-height,
      reputation: u10,
      articles-proposed: u0,
      votes-cast: u0,
      is-active: true
    })
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

(define-public (propose-article 
  (title (string-ascii 120))
  (content (string-utf8 1000))
  (category (string-ascii 50))
)
  (let
    (
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (new-article-id (+ (var-get article-nonce) u1))
      (category-count (default-to u0 (map-get? category-counts category)))
    )
    (asserts! (get is-active member-data) err-unauthorized)
    (asserts! (>= (get reputation member-data) (var-get minimum-reputation)) err-unauthorized)
    (asserts! (not (var-get constitution-locked)) err-invalid-status)
    
    (map-set articles new-article-id {
      title: title,
      content: content,
      proposer: tx-sender,
      category: category,
      created-at: stacks-block-height,
      status: status-draft,
      vote-start: u0,
      vote-end: u0,
      votes-for: u0,
      votes-against: u0,
      votes-abstain: u0,
      total-voters: u0,
      parent-article: none,
      amendment-count: u0
    })
    
    (map-set members tx-sender 
      (merge member-data { articles-proposed: (+ (get articles-proposed member-data) u1) })
    )
    
    (map-set category-counts category (+ category-count u1))
    (var-set article-nonce new-article-id)
    (ok new-article-id)
  )
)

(define-public (start-voting (article-id uint))
  (let
    (
      (article-data (unwrap! (map-get? articles article-id) err-not-found))
      (proposer (get proposer article-data))
    )
    (asserts! (is-eq tx-sender proposer) err-unauthorized)
    (asserts! (is-eq (get status article-data) status-draft) err-invalid-status)
    
    (map-set articles article-id
      (merge article-data {
        status: status-voting,
        vote-start: stacks-block-height,
        vote-end: (+ stacks-block-height voting-duration)
      })
    )
    (ok true)
  )
)

(define-public (cast-vote (article-id uint) (vote-type uint))
  (let
    (
      (article-data (unwrap! (map-get? articles article-id) err-not-found))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (existing-vote (map-get? vote-records { article-id: article-id, voter: tx-sender }))
      (voting-power (unwrap-panic (calculate-voting-power tx-sender)))
    )
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-eq (get status article-data) status-voting) err-invalid-status)
    (asserts! (<= stacks-block-height (get vote-end article-data)) err-voting-ended)
    (asserts! (get is-active member-data) err-unauthorized)
    (asserts! (or (is-eq vote-type u1) (or (is-eq vote-type u2) (is-eq vote-type u3))) err-invalid-parameters)
    
    (map-set vote-records { article-id: article-id, voter: tx-sender }
      {
        vote-type: vote-type,
        voting-power: voting-power,
        timestamp: stacks-block-height
      }
    )
    
    (map-set articles article-id
      (merge article-data {
        votes-for: (if (is-eq vote-type u1) (+ (get votes-for article-data) voting-power) (get votes-for article-data)),
        votes-against: (if (is-eq vote-type u2) (+ (get votes-against article-data) voting-power) (get votes-against article-data)),
        votes-abstain: (if (is-eq vote-type u3) (+ (get votes-abstain article-data) voting-power) (get votes-abstain article-data)),
        total-voters: (+ (get total-voters article-data) u1)
      })
    )
    
    (map-set members tx-sender
      (merge member-data {
        votes-cast: (+ (get votes-cast member-data) u1),
        reputation: (+ (get reputation member-data) u1)
      })
    )
    
    (map-set member-participation { member: tx-sender, article-id: article-id } true)
    (ok true)
  )
)

(define-public (finalize-voting (article-id uint))
  (let
    (
      (article-data (unwrap! (map-get? articles article-id) err-not-found))
      (votes-for (get votes-for article-data))
      (votes-against (get votes-against article-data))
      (total-votes (+ votes-for votes-against))
      (approval-rate (if (> total-votes u0) (/ (* votes-for u100) total-votes) u0))
      (quorum-met (unwrap-panic (check-quorum-met article-id)))
      (proposer (get proposer article-data))
      (proposer-data (unwrap! (map-get? members proposer) err-not-found))
    )
    (asserts! (is-eq (get status article-data) status-voting) err-invalid-status)
    (asserts! (> stacks-block-height (get vote-end article-data)) err-voting-active)
    
    (if (and quorum-met (>= approval-rate super-majority))
      (begin
        (map-set articles article-id (merge article-data { status: status-ratified }))
        (var-set total-ratified-articles (+ (var-get total-ratified-articles) u1))
        (map-set members proposer
          (merge proposer-data { reputation: (+ (get reputation proposer-data) u50) })
        )
        (ok status-ratified)
      )
      (begin
        (map-set articles article-id (merge article-data { status: status-rejected }))
        (ok status-rejected)
      )
    )
  )
)

(define-public (propose-amendment 
  (article-id uint)
  (proposed-content (string-utf8 1000))
  (rationale (string-utf8 500))
)
  (let
    (
      (article-data (unwrap! (map-get? articles article-id) err-not-found))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (new-amendment-id (+ (var-get amendment-nonce) u1))
    )
    (asserts! (is-eq (get status article-data) status-ratified) err-invalid-status)
    (asserts! (get is-active member-data) err-unauthorized)
    (asserts! (>= (get reputation member-data) (var-get minimum-reputation)) err-unauthorized)
    
    (map-set amendments new-amendment-id {
      article-id: article-id,
      proposer: tx-sender,
      original-content: (get content article-data),
      proposed-content: proposed-content,
      rationale: rationale,
      created-at: stacks-block-height,
      status: status-draft
    })
    
    (map-set articles article-id
      (merge article-data { amendment-count: (+ (get amendment-count article-data) u1) })
    )
    
    (var-set amendment-nonce new-amendment-id)
    (ok new-amendment-id)
  )
)

(define-public (delegate-vote (article-id uint) (delegate principal))
  (let
    (
      (article-data (unwrap! (map-get? articles article-id) err-not-found))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (delegate-data (unwrap! (map-get? members delegate) err-not-member))
    )
    (asserts! (is-eq (get status article-data) status-voting) err-invalid-status)
    (asserts! (get is-active member-data) err-unauthorized)
    (asserts! (get is-active delegate-data) err-unauthorized)
    (asserts! (not (is-eq tx-sender delegate)) err-invalid-parameters)
    
    (map-set delegations { delegator: tx-sender, article-id: article-id }
      {
        delegate: delegate,
        delegated-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (update-member-status (member principal) (is-active bool))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set members member (merge member-data { is-active: is-active }))
    (ok true)
  )
)

(define-public (lock-constitution)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set constitution-locked true)
    (ok true)
  )
)

(define-public (unlock-constitution)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set constitution-locked false)
    (ok true)
  )
)

(define-public (adjust-minimum-reputation (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-minimum u0) err-invalid-parameters)
    (var-set minimum-reputation new-minimum)
    (ok true)
  )
)

;; title: constitution-framework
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


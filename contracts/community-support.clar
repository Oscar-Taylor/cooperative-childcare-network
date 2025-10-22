;; Community Support Contract
;; Facilitates support groups, conflict resolution, recognition systems, and advocacy

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-member (err u105))
(define-constant err-already-resolved (err u106))

;; Data Variables
(define-data-var support-group-count uint u0)
(define-data-var resource-count uint u0)
(define-data-var dispute-count uint u0)
(define-data-var recognition-count uint u0)
(define-data-var policy-proposal-count uint u0)

;; Data Maps
(define-map support-groups
  uint
  {
    name: (string-ascii 50),
    organizer: principal,
    topic: (string-ascii 100),
    members: (list 30 principal),
    created-at: uint,
    active: bool
  }
)

(define-map resources
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 300),
    contributor: principal,
    category: (string-ascii 50),
    shared-at: uint,
    helpful-count: uint
  }
)

(define-map disputes
  uint
  {
    initiator: principal,
    respondent: principal,
    description: (string-ascii 300),
    mediator: (optional principal),
    status: (string-ascii 20),
    resolution: (string-ascii 300),
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map recognitions
  uint
  {
    recipient: principal,
    recognizer: principal,
    category: (string-ascii 50),
    message: (string-ascii 200),
    points: uint,
    given-at: uint
  }
)

(define-map policy-proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    votes-for: uint,
    votes-against: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map member-recognition-points
  principal
  uint
)

(define-map policy-votes
  { proposal-id: uint, voter: principal }
  bool
)

;; Private Functions
(define-private (is-group-member (group-id uint) (user principal))
  (match (map-get? support-groups group-id)
    group (is-some (index-of (get members group) user))
    false
  )
)

;; Public Functions

;; Create support group
(define-public (create-support-group (name (string-ascii 50)) (topic (string-ascii 100)))
  (let
    (
      (sender tx-sender)
      (group-id (+ (var-get support-group-count) u1))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len topic) u0) err-invalid-input)
    (map-set support-groups group-id {
      name: name,
      organizer: sender,
      topic: topic,
      members: (list sender),
      created-at: stacks-block-height,
      active: true
    })
    (var-set support-group-count group-id)
    (ok group-id)
  )
)

;; Join support group
(define-public (join-support-group (group-id uint))
  (let
    (
      (sender tx-sender)
      (group (unwrap! (map-get? support-groups group-id) err-not-found))
      (current-members (get members group))
    )
    (asserts! (get active group) err-invalid-input)
    (asserts! (not (is-some (index-of current-members sender))) err-already-exists)
    (asserts! (< (len current-members) u30) err-invalid-input)
    (map-set support-groups group-id (merge group {
      members: (unwrap! (as-max-len? (append current-members sender) u30) err-invalid-input)
    }))
    (ok true)
  )
)

;; Share resource
(define-public (share-resource (title (string-ascii 100)) (description (string-ascii 300)) (category (string-ascii 50)))
  (let
    (
      (sender tx-sender)
      (resource-id (+ (var-get resource-count) u1))
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (map-set resources resource-id {
      title: title,
      description: description,
      contributor: sender,
      category: category,
      shared-at: stacks-block-height,
      helpful-count: u0
    })
    (var-set resource-count resource-id)
    (ok resource-id)
  )
)

;; Mark resource as helpful
(define-public (mark-helpful (resource-id uint))
  (let
    (
      (resource (unwrap! (map-get? resources resource-id) err-not-found))
    )
    (map-set resources resource-id (merge resource {
      helpful-count: (+ (get helpful-count resource) u1)
    }))
    (ok true)
  )
)

;; Initiate dispute resolution
(define-public (initiate-dispute (respondent principal) (description (string-ascii 300)))
  (let
    (
      (sender tx-sender)
      (dispute-id (+ (var-get dispute-count) u1))
    )
    (asserts! (not (is-eq sender respondent)) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (map-set disputes dispute-id {
      initiator: sender,
      respondent: respondent,
      description: description,
      mediator: none,
      status: "open",
      resolution: "",
      created-at: stacks-block-height,
      resolved-at: none
    })
    (var-set dispute-count dispute-id)
    (ok dispute-id)
  )
)

;; Assign mediator to dispute
(define-public (assign-mediator (dispute-id uint) (mediator principal))
  (let
    (
      (sender tx-sender)
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
    )
    (asserts! (or (is-eq sender (get initiator dispute)) (is-eq sender (get respondent dispute))) err-unauthorized)
    (asserts! (is-eq (get status dispute) "open") err-already-resolved)
    (map-set disputes dispute-id (merge dispute {
      mediator: (some mediator),
      status: "mediation"
    }))
    (ok true)
  )
)

;; Resolve dispute
(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 300)))
  (let
    (
      (sender tx-sender)
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
      (mediator (unwrap! (get mediator dispute) err-unauthorized))
    )
    (asserts! (is-eq sender mediator) err-unauthorized)
    (asserts! (not (is-eq (get status dispute) "resolved")) err-already-resolved)
    (asserts! (> (len resolution) u0) err-invalid-input)
    (map-set disputes dispute-id (merge dispute {
      status: "resolved",
      resolution: resolution,
      resolved-at: (some stacks-block-height)
    }))
    (ok true)
  )
)

;; Give recognition
(define-public (give-recognition (recipient principal) (category (string-ascii 50)) (message (string-ascii 200)) (points uint))
  (let
    (
      (sender tx-sender)
      (recognition-id (+ (var-get recognition-count) u1))
      (current-points (default-to u0 (map-get? member-recognition-points recipient)))
    )
    (asserts! (not (is-eq sender recipient)) err-invalid-input)
    (asserts! (> (len message) u0) err-invalid-input)
    (asserts! (> points u0) err-invalid-input)
    (map-set recognitions recognition-id {
      recipient: recipient,
      recognizer: sender,
      category: category,
      message: message,
      points: points,
      given-at: stacks-block-height
    })
    (map-set member-recognition-points recipient (+ current-points points))
    (var-set recognition-count recognition-id)
    (ok recognition-id)
  )
)

;; Create policy proposal
(define-public (create-policy-proposal (title (string-ascii 100)) (description (string-ascii 500)) (category (string-ascii 50)))
  (let
    (
      (sender tx-sender)
      (proposal-id (+ (var-get policy-proposal-count) u1))
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (map-set policy-proposals proposal-id {
      proposer: sender,
      title: title,
      description: description,
      category: category,
      votes-for: u0,
      votes-against: u0,
      status: "active",
      created-at: stacks-block-height
    })
    (var-set policy-proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on policy proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (sender tx-sender)
      (proposal (unwrap! (map-get? policy-proposals proposal-id) err-not-found))
      (vote-key { proposal-id: proposal-id, voter: sender })
    )
    (asserts! (is-eq (get status proposal) "active") err-invalid-input)
    (asserts! (is-none (map-get? policy-votes vote-key)) err-already-exists)
    (map-set policy-votes vote-key true)
    (if vote-for
      (map-set policy-proposals proposal-id (merge proposal {
        votes-for: (+ (get votes-for proposal) u1)
      }))
      (map-set policy-proposals proposal-id (merge proposal {
        votes-against: (+ (get votes-against proposal) u1)
      }))
    )
    (ok true)
  )
)

;; Close policy proposal
(define-public (close-proposal (proposal-id uint))
  (let
    (
      (sender tx-sender)
      (proposal (unwrap! (map-get? policy-proposals proposal-id) err-not-found))
    )
    (asserts! (is-eq sender (get proposer proposal)) err-unauthorized)
    (asserts! (is-eq (get status proposal) "active") err-invalid-input)
    (map-set policy-proposals proposal-id (merge proposal {
      status: "closed"
    }))
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-support-group (group-id uint))
  (ok (map-get? support-groups group-id))
)

(define-read-only (get-resource (resource-id uint))
  (ok (map-get? resources resource-id))
)

(define-read-only (get-dispute (dispute-id uint))
  (ok (map-get? disputes dispute-id))
)

(define-read-only (get-recognition (recognition-id uint))
  (ok (map-get? recognitions recognition-id))
)

(define-read-only (get-policy-proposal (proposal-id uint))
  (ok (map-get? policy-proposals proposal-id))
)

(define-read-only (get-member-points (member principal))
  (ok (default-to u0 (map-get? member-recognition-points member)))
)

(define-read-only (get-stats)
  (ok {
    support-group-count: (var-get support-group-count),
    resource-count: (var-get resource-count),
    dispute-count: (var-get dispute-count),
    recognition-count: (var-get recognition-count),
    policy-proposal-count: (var-get policy-proposal-count)
  })
)

;; title: community-support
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


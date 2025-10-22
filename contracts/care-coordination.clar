;; Care Coordination Contract
;; Manages childcare sharing, scheduling, parent education, emergency care, and development tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-available (err u105))

;; Data Variables
(define-data-var member-count uint u0)
(define-data-var care-session-count uint u0)
(define-data-var skill-count uint u0)
(define-data-var milestone-count uint u0)
(define-data-var emergency-contact-count uint u0)

;; Data Maps
(define-map members
  principal
  {
    name: (string-ascii 50),
    children-count: uint,
    hours-contributed: uint,
    hours-received: uint,
    skills: (list 10 uint),
    emergency-available: bool,
    registered-at: uint
  }
)

(define-map care-sessions
  uint
  {
    provider: principal,
    receiver: principal,
    duration: uint,
    date: uint,
    status: (string-ascii 20),
    notes: (string-ascii 200)
  }
)

(define-map skills
  uint
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    teacher: principal,
    enrolled: (list 20 principal)
  }
)

(define-map milestones
  uint
  {
    child-id: (string-ascii 50),
    parent: principal,
    milestone-type: (string-ascii 50),
    description: (string-ascii 200),
    date: uint,
    shared: bool
  }
)

(define-map emergency-contacts
  uint
  {
    member: principal,
    backup-provider: principal,
    activated-at: uint,
    duration: uint,
    status: (string-ascii 20)
  }
)

;; Private Functions
(define-private (is-member (user principal))
  (is-some (map-get? members user))
)

;; Public Functions

;; Register new member
(define-public (register-member (name (string-ascii 50)) (children-count uint))
  (let
    (
      (sender tx-sender)
    )
    (asserts! (not (is-member sender)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    (map-set members sender {
      name: name,
      children-count: children-count,
      hours-contributed: u0,
      hours-received: u0,
      skills: (list),
      emergency-available: false,
      registered-at: stacks-block-height
    })
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

;; Update member profile
(define-public (update-member-profile (children-count uint) (emergency-available bool))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-found))
    )
    (map-set members sender (merge member-data {
      children-count: children-count,
      emergency-available: emergency-available
    }))
    (ok true)
  )
)

;; Schedule care session
(define-public (schedule-care-session (receiver principal) (duration uint) (date uint) (notes (string-ascii 200)))
  (let
    (
      (sender tx-sender)
      (session-id (+ (var-get care-session-count) u1))
    )
    (asserts! (is-member sender) err-unauthorized)
    (asserts! (is-member receiver) err-unauthorized)
    (asserts! (> duration u0) err-invalid-input)
    (map-set care-sessions session-id {
      provider: sender,
      receiver: receiver,
      duration: duration,
      date: date,
      status: "scheduled",
      notes: notes
    })
    (var-set care-session-count session-id)
    (ok session-id)
  )
)

;; Complete care session
(define-public (complete-care-session (session-id uint))
  (let
    (
      (sender tx-sender)
      (session (unwrap! (map-get? care-sessions session-id) err-not-found))
      (provider (get provider session))
      (receiver (get receiver session))
      (duration (get duration session))
      (provider-data (unwrap! (map-get? members provider) err-not-found))
      (receiver-data (unwrap! (map-get? members receiver) err-not-found))
    )
    (asserts! (or (is-eq sender provider) (is-eq sender receiver)) err-unauthorized)
    (map-set care-sessions session-id (merge session { status: "completed" }))
    (map-set members provider (merge provider-data {
      hours-contributed: (+ (get hours-contributed provider-data) duration)
    }))
    (map-set members receiver (merge receiver-data {
      hours-received: (+ (get hours-received receiver-data) duration)
    }))
    (ok true)
  )
)

;; Create skill sharing session
(define-public (create-skill (name (string-ascii 50)) (description (string-ascii 200)))
  (let
    (
      (sender tx-sender)
      (skill-id (+ (var-get skill-count) u1))
    )
    (asserts! (is-member sender) err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-input)
    (map-set skills skill-id {
      name: name,
      description: description,
      teacher: sender,
      enrolled: (list)
    })
    (var-set skill-count skill-id)
    (ok skill-id)
  )
)

;; Enroll in skill session
(define-public (enroll-in-skill (skill-id uint))
  (let
    (
      (sender tx-sender)
      (skill (unwrap! (map-get? skills skill-id) err-not-found))
      (current-enrolled (get enrolled skill))
    )
    (asserts! (is-member sender) err-unauthorized)
    (asserts! (< (len current-enrolled) u20) err-invalid-input)
    (map-set skills skill-id (merge skill {
      enrolled: (unwrap! (as-max-len? (append current-enrolled sender) u20) err-invalid-input)
    }))
    (ok true)
  )
)

;; Record child milestone
(define-public (record-milestone (child-id (string-ascii 50)) (milestone-type (string-ascii 50)) (description (string-ascii 200)) (shared bool))
  (let
    (
      (sender tx-sender)
      (milestone-id (+ (var-get milestone-count) u1))
    )
    (asserts! (is-member sender) err-unauthorized)
    (asserts! (> (len child-id) u0) err-invalid-input)
    (map-set milestones milestone-id {
      child-id: child-id,
      parent: sender,
      milestone-type: milestone-type,
      description: description,
      date: stacks-block-height,
      shared: shared
    })
    (var-set milestone-count milestone-id)
    (ok milestone-id)
  )
)

;; Request emergency care
(define-public (request-emergency-care (backup-provider principal) (duration uint))
  (let
    (
      (sender tx-sender)
      (contact-id (+ (var-get emergency-contact-count) u1))
      (backup-data (unwrap! (map-get? members backup-provider) err-not-found))
    )
    (asserts! (is-member sender) err-unauthorized)
    (asserts! (get emergency-available backup-data) err-not-available)
    (asserts! (> duration u0) err-invalid-input)
    (map-set emergency-contacts contact-id {
      member: sender,
      backup-provider: backup-provider,
      activated-at: stacks-block-height,
      duration: duration,
      status: "active"
    })
    (var-set emergency-contact-count contact-id)
    (ok contact-id)
  )
)

;; Complete emergency care
(define-public (complete-emergency-care (contact-id uint))
  (let
    (
      (sender tx-sender)
      (contact (unwrap! (map-get? emergency-contacts contact-id) err-not-found))
    )
    (asserts! (or (is-eq sender (get member contact)) (is-eq sender (get backup-provider contact))) err-unauthorized)
    (map-set emergency-contacts contact-id (merge contact { status: "completed" }))
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-member (user principal))
  (ok (map-get? members user))
)

(define-read-only (get-care-session (session-id uint))
  (ok (map-get? care-sessions session-id))
)

(define-read-only (get-skill (skill-id uint))
  (ok (map-get? skills skill-id))
)

(define-read-only (get-milestone (milestone-id uint))
  (ok (map-get? milestones milestone-id))
)

(define-read-only (get-emergency-contact (contact-id uint))
  (ok (map-get? emergency-contacts contact-id))
)

(define-read-only (get-stats)
  (ok {
    member-count: (var-get member-count),
    care-session-count: (var-get care-session-count),
    skill-count: (var-get skill-count),
    milestone-count: (var-get milestone-count),
    emergency-contact-count: (var-get emergency-contact-count)
  })
)

;; title: care-coordination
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


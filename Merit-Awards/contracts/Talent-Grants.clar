;; Skill-Based Scholarship System Smart Contract
;; This contract manages scholarship programs based on verified skills and achievements
;; It allows administrators to create scholarship programs, verify skills, and distribute awards

;; Error constants for various validation and authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-SCHOLARSHIP-NOT-FOUND (err u101))
(define-constant ERR-SKILL-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-ALREADY-APPLIED (err u104))
(define-constant ERR-APPLICATION-NOT-FOUND (err u105))
(define-constant ERR-INVALID-PARAMETERS (err u106))
(define-constant ERR-SCHOLARSHIP-INACTIVE (err u107))
(define-constant ERR-ALREADY-AWARDED (err u108))
(define-constant ERR-SKILL-NOT-VERIFIED (err u109))
(define-constant ERR-DEADLINE-PASSED (err u110))
(define-constant ERR-MINIMUM-REQUIREMENTS-NOT-MET (err u111))
(define-constant ERR-VERIFIER-NOT-AUTHORIZED (err u112))

;; Contract owner principal - has administrative privileges
(define-constant CONTRACT-OWNER tx-sender)

;; Data variable to track the next scholarship ID for unique identification
(define-data-var next-scholarship-id uint u1)

;; Data variable to track the next skill ID for unique identification
(define-data-var next-skill-id uint u1)

;; Map to store scholarship program details with comprehensive information
(define-map scholarships
    { scholarship-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        award-amount: uint,
        max-recipients: uint,
        current-recipients: uint,
        deadline: uint,
        required-skills: (list 10 uint),
        minimum-skill-level: uint,
        is-active: bool,
        creator: principal
    }
)

;; Map to store skill definitions and verification requirements
(define-map skills
    { skill-id: uint }
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        verification-criteria: (string-ascii 300),
        is-active: bool,
        creator: principal
    }
)

;; Map to store verified skills for each user with verification details
(define-map user-skills
    { user: principal, skill-id: uint }
    {
        level: uint,
        verified-at: uint,
        verifier: principal,
        evidence-hash: (string-ascii 64)
    }
)

;; Map to track scholarship applications with status information
(define-map scholarship-applications
    { user: principal, scholarship-id: uint }
    {
        applied-at: uint,
        status: (string-ascii 20),
        skills-submitted: (list 10 uint),
        evidence-hashes: (list 10 (string-ascii 64))
    }
)

;; Map to track scholarship awards and payment status
(define-map scholarship-awards
    { user: principal, scholarship-id: uint }
    {
        awarded-at: uint,
        amount: uint,
        paid: bool,
        payment-tx: (optional (string-ascii 64))
    }
)

;; Map to authorize skill verifiers for quality control
(define-map authorized-verifiers
    { verifier: principal, skill-id: uint }
    { authorized: bool, authorized-at: uint }
)

;; Read-only function to get scholarship details by ID
(define-read-only (get-scholarship (scholarship-id uint))
    (map-get? scholarships { scholarship-id: scholarship-id })
)

;; Read-only function to get skill details by ID
(define-read-only (get-skill (skill-id uint))
    (map-get? skills { skill-id: skill-id })
)

;; Read-only function to check if a user has a verified skill at minimum level
(define-read-only (get-user-skill (user principal) (skill-id uint))
    (map-get? user-skills { user: user, skill-id: skill-id })
)

;; Read-only function to get scholarship application details
(define-read-only (get-application (user principal) (scholarship-id uint))
    (map-get? scholarship-applications { user: user, scholarship-id: scholarship-id })
)

;; Read-only function to get scholarship award details
(define-read-only (get-award (user principal) (scholarship-id uint))
    (map-get? scholarship-awards { user: user, scholarship-id: scholarship-id })
)

;; Read-only function to check if a verifier is authorized for a specific skill
(define-read-only (is-authorized-verifier (verifier principal) (skill-id uint))
    (default-to false (get authorized (map-get? authorized-verifiers { verifier: verifier, skill-id: skill-id })))
)

;; Read-only function to get the current scholarship ID counter
(define-read-only (get-next-scholarship-id)
    (var-get next-scholarship-id)
)

;; Read-only function to get the current skill ID counter
(define-read-only (get-next-skill-id)
    (var-get next-skill-id)
)

;; Read-only function to check if user meets scholarship requirements
(define-read-only (check-scholarship-eligibility (user principal) (scholarship-id uint))
    (match (get-scholarship scholarship-id)
        scholarship-data
        (let (
            (required-skills (get required-skills scholarship-data))
            (min-level (get minimum-skill-level scholarship-data))
            (deadline (get deadline scholarship-data))
            (is-active (get is-active scholarship-data))
        )
        (and 
            is-active
            (> deadline block-height)
            (check-user-has-required-skills user required-skills min-level)
        ))
        false
    )
)

;; Private function to check if user has all required skills at minimum level
(define-private (check-user-has-required-skills (user principal) (required-skills (list 10 uint)) (min-level uint))
    (fold check-single-skill-requirement required-skills true)
)

;; Private helper function for skill requirement checking
(define-private (check-single-skill-requirement (skill-id uint) (acc bool))
    (and acc
        (match (get-user-skill tx-sender skill-id)
            user-skill-data (>= (get level user-skill-data) (var-get next-skill-id))
            false
        )
    )
)

;; Private function to validate description input
(define-private (is-valid-description (description (string-ascii 500)))
    (and 
        (> (len description) u0)
        (<= (len description) u500)
    )
)

;; Private function to validate required skills list
(define-private (is-valid-skills-list (skills-list (list 10 uint)))
    (and 
        (> (len skills-list) u0)
        (<= (len skills-list) u10)
    )
)

;; Private function to validate verification criteria
(define-private (is-valid-verification-criteria (criteria (string-ascii 300)))
    (and 
        (> (len criteria) u0)
        (<= (len criteria) u300)
    )
)

;; Private function to validate evidence hashes list
(define-private (is-valid-evidence-hashes (hashes (list 10 (string-ascii 64))))
    (and 
        (> (len hashes) u0)
        (<= (len hashes) u10)
    )
)

;; Private function to validate principal (not zero address equivalent)
(define-private (is-valid-principal (user principal))
    (not (is-eq user 'SP000000000000000000002Q6VF78))
)

;; Public function to create a new scholarship program
;; Only contract owner or authorized users can create scholarships
(define-public (create-scholarship 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (award-amount uint)
    (max-recipients uint)
    (deadline uint)
    (required-skills (list 10 uint))
    (minimum-skill-level uint)
)
    (let (
        (scholarship-id (var-get next-scholarship-id))
    )
    (if (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-creator tx-sender))
        (begin
            ;; Validate input parameters
            (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
            (asserts! (is-valid-description description) ERR-INVALID-PARAMETERS)
            (asserts! (> award-amount u0) ERR-INVALID-PARAMETERS)
            (asserts! (> max-recipients u0) ERR-INVALID-PARAMETERS)
            (asserts! (> deadline block-height) ERR-INVALID-PARAMETERS)
            (asserts! (> minimum-skill-level u0) ERR-INVALID-PARAMETERS)
            (asserts! (is-valid-skills-list required-skills) ERR-INVALID-PARAMETERS)
            
            ;; Store scholarship data with validated inputs
            (map-set scholarships
                { scholarship-id: scholarship-id }
                {
                    title: title,
                    description: description,
                    award-amount: award-amount,
                    max-recipients: max-recipients,
                    current-recipients: u0,
                    deadline: deadline,
                    required-skills: required-skills,
                    minimum-skill-level: minimum-skill-level,
                    is-active: true,
                    creator: tx-sender
                }
            )
            
            ;; Increment scholarship ID counter
            (var-set next-scholarship-id (+ scholarship-id u1))
            (ok scholarship-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Public function to create a new skill definition
;; Skills define what can be verified and awarded
(define-public (create-skill 
    (name (string-ascii 50))
    (description (string-ascii 200))
    (verification-criteria (string-ascii 300))
)
    (let (
        (skill-id (var-get next-skill-id))
    )
    (if (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-creator tx-sender))
        (begin
            ;; Validate input parameters
            (asserts! (> (len name) u0) ERR-INVALID-PARAMETERS)
            (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
            (asserts! (is-valid-verification-criteria verification-criteria) ERR-INVALID-PARAMETERS)
            
            ;; Store skill data with validated inputs
            (map-set skills
                { skill-id: skill-id }
                {
                    name: name,
                    description: description,
                    verification-criteria: verification-criteria,
                    is-active: true,
                    creator: tx-sender
                }
            )
            
            ;; Increment skill ID counter
            (var-set next-skill-id (+ skill-id u1))
            (ok skill-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Public function to verify a user's skill
;; Only authorized verifiers can verify skills for quality assurance
(define-public (verify-user-skill 
    (user principal)
    (skill-id uint)
    (level uint)
    (evidence-hash (string-ascii 64))
)
    (begin
        ;; Validate user principal
        (asserts! (is-valid-principal user) ERR-INVALID-PARAMETERS)
        
        ;; Check if skill exists
        (asserts! (is-some (get-skill skill-id)) ERR-SKILL-NOT-FOUND)
        
        ;; Check if verifier is authorized for this skill
        (asserts! (is-authorized-verifier tx-sender skill-id) ERR-VERIFIER-NOT-AUTHORIZED)
        
        ;; Validate parameters
        (asserts! (> level u0) ERR-INVALID-PARAMETERS)
        (asserts! (> (len evidence-hash) u0) ERR-INVALID-PARAMETERS)
        
        ;; Store verified skill data with validated user
        (map-set user-skills
            { user: user, skill-id: skill-id }
            {
                level: level,
                verified-at: block-height,
                verifier: tx-sender,
                evidence-hash: evidence-hash
            }
        )
        
        (ok true)
    )
)

;; Public function to apply for a scholarship
;; Users can apply by submitting their verified skills and evidence
(define-public (apply-for-scholarship 
    (scholarship-id uint)
    (skills-submitted (list 10 uint))
    (evidence-hashes (list 10 (string-ascii 64)))
)
    (let (
        (scholarship-data (unwrap! (get-scholarship scholarship-id) ERR-SCHOLARSHIP-NOT-FOUND))
        (existing-application (get-application tx-sender scholarship-id))
    )
    (begin
        ;; Validate input parameters
        (asserts! (is-valid-skills-list skills-submitted) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-evidence-hashes evidence-hashes) ERR-INVALID-PARAMETERS)
        
        ;; Check if scholarship is active and deadline hasn't passed
        (asserts! (get is-active scholarship-data) ERR-SCHOLARSHIP-INACTIVE)
        (asserts! (> (get deadline scholarship-data) block-height) ERR-DEADLINE-PASSED)
        
        ;; Check if user hasn't already applied
        (asserts! (is-none existing-application) ERR-ALREADY-APPLIED)
        
        ;; Check if user meets eligibility requirements
        (asserts! (check-scholarship-eligibility tx-sender scholarship-id) ERR-MINIMUM-REQUIREMENTS-NOT-MET)
        
        ;; Store application data with validated inputs
        (map-set scholarship-applications
            { user: tx-sender, scholarship-id: scholarship-id }
            {
                applied-at: block-height,
                status: "pending",
                skills-submitted: skills-submitted,
                evidence-hashes: evidence-hashes
            }
        )
        
        (ok true)
    ))
)

;; Public function to award scholarship to qualified applicant
;; Only scholarship creators or contract owner can award scholarships
(define-public (award-scholarship (user principal) (scholarship-id uint))
    (let (
        (scholarship-data (unwrap! (get-scholarship scholarship-id) ERR-SCHOLARSHIP-NOT-FOUND))
        (application-data (unwrap! (get-application user scholarship-id) ERR-APPLICATION-NOT-FOUND))
        (existing-award (get-award user scholarship-id))
    )
    (begin
        ;; Validate user principal
        (asserts! (is-valid-principal user) ERR-INVALID-PARAMETERS)
        
        ;; Check authorization
        (asserts! (or 
            (is-eq tx-sender CONTRACT-OWNER)
            (is-eq tx-sender (get creator scholarship-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Check if scholarship is still active
        (asserts! (get is-active scholarship-data) ERR-SCHOLARSHIP-INACTIVE)
        
        ;; Check if not already awarded
        (asserts! (is-none existing-award) ERR-ALREADY-AWARDED)
        
        ;; Check if there are available spots
        (asserts! (< (get current-recipients scholarship-data) (get max-recipients scholarship-data)) ERR-INSUFFICIENT-FUNDS)
        
        ;; Check if user meets requirements
        (asserts! (check-scholarship-eligibility user scholarship-id) ERR-MINIMUM-REQUIREMENTS-NOT-MET)
        
        ;; Update application status
        (map-set scholarship-applications
            { user: user, scholarship-id: scholarship-id }
            (merge application-data { status: "awarded" })
        )
        
        ;; Create award record with validated user
        (map-set scholarship-awards
            { user: user, scholarship-id: scholarship-id }
            {
                awarded-at: block-height,
                amount: (get award-amount scholarship-data),
                paid: false,
                payment-tx: none
            }
        )
        
        ;; Update scholarship recipient count
        (map-set scholarships
            { scholarship-id: scholarship-id }
            (merge scholarship-data { 
                current-recipients: (+ (get current-recipients scholarship-data) u1)
            })
        )
        
        (ok true)
    ))
)

;; Public function to authorize skill verifiers
;; Only contract owner can authorize verifiers to maintain quality
(define-public (authorize-verifier (verifier principal) (skill-id uint))
    (begin
        ;; Only contract owner can authorize verifiers
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Validate verifier principal
        (asserts! (is-valid-principal verifier) ERR-INVALID-PARAMETERS)
        
        ;; Check if skill exists
        (asserts! (is-some (get-skill skill-id)) ERR-SKILL-NOT-FOUND)
        
        ;; Authorize the verifier with validated principal
        (map-set authorized-verifiers
            { verifier: verifier, skill-id: skill-id }
            { authorized: true, authorized-at: block-height }
        )
        
        (ok true)
    )
)

;; Public function to deactivate a scholarship program
;; Only scholarship creator or contract owner can deactivate
(define-public (deactivate-scholarship (scholarship-id uint))
    (let (
        (scholarship-data (unwrap! (get-scholarship scholarship-id) ERR-SCHOLARSHIP-NOT-FOUND))
    )
    (begin
        ;; Check authorization
        (asserts! (or 
            (is-eq tx-sender CONTRACT-OWNER)
            (is-eq tx-sender (get creator scholarship-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Update scholarship to inactive status
        (map-set scholarships
            { scholarship-id: scholarship-id }
            (merge scholarship-data { is-active: false })
        )
        
        (ok true)
    ))
)

;; Public function to mark scholarship payment as completed
;; Used to track actual payment completion with transaction reference
(define-public (mark-payment-completed 
    (user principal) 
    (scholarship-id uint) 
    (payment-tx (string-ascii 64))
)
    (let (
        (award-data (unwrap! (get-award user scholarship-id) ERR-APPLICATION-NOT-FOUND))
        (scholarship-data (unwrap! (get-scholarship scholarship-id) ERR-SCHOLARSHIP-NOT-FOUND))
    )
    (begin
        ;; Validate user principal
        (asserts! (is-valid-principal user) ERR-INVALID-PARAMETERS)
        
        ;; Check authorization
        (asserts! (or 
            (is-eq tx-sender CONTRACT-OWNER)
            (is-eq tx-sender (get creator scholarship-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Update award payment status with validated user
        (map-set scholarship-awards
            { user: user, scholarship-id: scholarship-id }
            (merge award-data { 
                paid: true,
                payment-tx: (some payment-tx)
            })
        )
        
        (ok true)
    ))
)

;; Private function to check if user is authorized to create scholarships/skills
(define-private (is-authorized-creator (user principal))
    (is-eq user CONTRACT-OWNER)
)
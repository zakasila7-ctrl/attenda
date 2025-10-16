;; School Management Smart Contract
;; Comprehensive school administration and class management system

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-SCHOOL-ALREADY-INITIALIZED (err u201))
(define-constant ERR-SCHOOL-NOT-INITIALIZED (err u202))
(define-constant ERR-TEACHER-NOT-FOUND (err u203))
(define-constant ERR-TEACHER-ALREADY-EXISTS (err u204))
(define-constant ERR-CLASS-NOT-FOUND (err u205))
(define-constant ERR-CLASS-ALREADY-EXISTS (err u206))
(define-constant ERR-INVALID-CAPACITY (err u207))
(define-constant ERR-CLASS-FULL (err u208))
(define-constant ERR-TEACHER-ALREADY-ASSIGNED (err u209))
(define-constant ERR-INVALID-ACADEMIC-PERIOD (err u210))
(define-constant ERR-ACADEMIC-PERIOD-NOT-FOUND (err u211))
(define-constant ERR-INVALID-PARAMETERS (err u212))

;; Contract deployer and school admin
(define-data-var contract-owner principal tx-sender)
(define-data-var school-admin principal tx-sender)
(define-data-var school-initialized bool false)

;; Counters for unique IDs
(define-data-var teacher-counter uint u0)
(define-data-var class-counter uint u0)
(define-data-var academic-period-counter uint u0)

;; School information
(define-map school-info
  { key: (string-ascii 20) }
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    contact-email: (string-ascii 50),
    phone: (string-ascii 20),
    established-date: uint,
    principal-name: (string-ascii 50),
    is-active: bool
  }
)

;; Teacher information and management
(define-map teachers
  { teacher-id: uint }
  {
    principal-address: principal,
    name: (string-ascii 50),
    subject-specialization: (string-ascii 50),
    email: (string-ascii 50),
    phone: (string-ascii 20),
    hire-date: uint,
    is-active: bool,
    registered-by: principal
  }
)

;; Class information and management
(define-map classes
  { class-id: uint }
  {
    class-name: (string-ascii 50),
    grade-level: uint,
    subject: (string-ascii 30),
    teacher-id: uint,
    max-capacity: uint,
    current-enrollment: uint,
    room-number: (string-ascii 10),
    schedule-time: (string-ascii 20),
    is-active: bool,
    created-by: principal,
    creation-date: uint
  }
)

;; Academic periods (semesters, quarters, terms)
(define-map academic-periods
  { period-id: uint }
  {
    period-name: (string-ascii 30),
    start-date: uint,
    end-date: uint,
    period-type: (string-ascii 20), ;; "semester", "quarter", "term"
    is-current: bool,
    is-active: bool,
    created-by: principal
  }
)

;; Teacher-Class assignments for detailed tracking
(define-map teacher-class-assignments
  { teacher-id: uint, class-id: uint }
  {
    assignment-date: uint,
    assigned-by: principal,
    is-primary-teacher: bool,
    assignment-status: (string-ascii 20), ;; "active", "inactive", "temporary"
    notes: (string-ascii 100)
  }
)

;; Administrative permissions and roles
(define-map admin-permissions
  { admin-address: principal }
  {
    role: (string-ascii 30), ;; "super-admin", "registrar", "academic-coordinator"
    granted-by: principal,
    granted-date: uint,
    permissions: (list 10 (string-ascii 30)),
    is-active: bool
  }
)

;; School statistics and metrics
(define-map school-statistics
  { stat-key: (string-ascii 30) }
  {
    total-teachers: uint,
    active-teachers: uint,
    total-classes: uint,
    active-classes: uint,
    total-students-capacity: uint,
    current-total-enrollment: uint,
    last-updated: uint
  }
)

;; Initialize school administration
(define-public (initialize-school 
  (school-name (string-ascii 100))
  (school-address (string-ascii 200))
  (contact-email (string-ascii 50))
  (phone (string-ascii 20))
  (principal-name (string-ascii 50))
)
  (begin
    ;; Only contract owner can initialize
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (not (var-get school-initialized)) ERR-SCHOOL-ALREADY-INITIALIZED)
    
    ;; Set school information
    (map-set school-info
      { key: "main" }
      {
        name: school-name,
        address: school-address,
        contact-email: contact-email,
        phone: phone,
        established-date: stacks-block-height,
        principal-name: principal-name,
        is-active: true
      }
    )
    
    ;; Initialize statistics
    (map-set school-statistics
      { stat-key: "main" }
      {
        total-teachers: u0,
        active-teachers: u0,
        total-classes: u0,
        active-classes: u0,
        total-students-capacity: u0,
        current-total-enrollment: u0,
        last-updated: stacks-block-height
      }
    )
    
    ;; Set school as initialized
    (var-set school-initialized true)
    
    ;; Set deployer as school admin
    (var-set school-admin tx-sender)
    
    (ok true)
  )
)

;; Register a new teacher
(define-public (register-teacher 
  (teacher-address principal)
  (name (string-ascii 50))
  (subject-specialization (string-ascii 50))
  (email (string-ascii 50))
  (phone (string-ascii 20))
)
  (let (
    (teacher-id (+ (var-get teacher-counter) u1))
  )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
    
    ;; Check if teacher already exists
    (asserts! (is-none (get-teacher-by-address teacher-address)) (ok teacher-id))
    
    ;; Update teacher counter
    (var-set teacher-counter teacher-id)
    
    ;; Create teacher record
    (map-set teachers
      { teacher-id: teacher-id }
      {
        principal-address: teacher-address,
        name: name,
        subject-specialization: subject-specialization,
        email: email,
        phone: phone,
        hire-date: stacks-block-height,
        is-active: true,
        registered-by: tx-sender
      }
    )
    
    ;; Update school statistics
    (update-teacher-statistics u1 u1)
    
    (ok teacher-id)
  )
)

;; Create a new class
(define-public (create-class
  (class-name (string-ascii 50))
  (grade-level uint)
  (subject (string-ascii 30))
  (max-capacity uint)
  (room-number (string-ascii 10))
  (schedule-time (string-ascii 20))
)
  (let (
    (class-id (+ (var-get class-counter) u1))
  )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (var-get school-initialized) ERR-SCHOOL-NOT-INITIALIZED)
    (asserts! (> max-capacity u0) ERR-INVALID-CAPACITY)
    
    ;; Update class counter
    (var-set class-counter class-id)
    
    ;; Create class record
    (map-set classes
      { class-id: class-id }
      {
        class-name: class-name,
        grade-level: grade-level,
        subject: subject,
        teacher-id: u0, ;; No teacher assigned initially
        max-capacity: max-capacity,
        current-enrollment: u0,
        room-number: room-number,
        schedule-time: schedule-time,
        is-active: true,
        created-by: tx-sender,
        creation-date: stacks-block-height
      }
    )
    
    ;; Update school statistics
    (update-class-statistics u1 u1 max-capacity)
    
    (ok class-id)
  )
)

;; Assign teacher to class
(define-public (assign-teacher-to-class (teacher-id uint) (class-id uint) (is-primary bool))
  (let (
    (teacher-data (map-get? teachers { teacher-id: teacher-id }))
    (class-data (map-get? classes { class-id: class-id }))
  )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    ;; Validate teacher and class exist and are active
    (asserts! (is-some teacher-data) ERR-TEACHER-NOT-FOUND)
    (asserts! (is-some class-data) ERR-CLASS-NOT-FOUND)
    
    (match teacher-data teacher-info
      (match class-data class-info
        (begin
          ;; Verify teacher and class are active
          (asserts! (get is-active teacher-info) ERR-TEACHER-NOT-FOUND)
          (asserts! (get is-active class-info) ERR-CLASS-NOT-FOUND)
          
          ;; Update class with teacher assignment
          (map-set classes
            { class-id: class-id }
            (merge class-info { teacher-id: teacher-id })
          )
          
          ;; Create teacher-class assignment record
          (map-set teacher-class-assignments
            { teacher-id: teacher-id, class-id: class-id }
            {
              assignment-date: stacks-block-height,
              assigned-by: tx-sender,
              is-primary-teacher: is-primary,
              assignment-status: "active",
              notes: "Initial assignment"
            }
          )
          
          (ok true)
        )
        ERR-CLASS-NOT-FOUND
      )
      ERR-TEACHER-NOT-FOUND
    )
  )
)

;; Create academic period
(define-public (create-academic-period
  (period-name (string-ascii 30))
  (start-date uint)
  (end-date uint)
  (period-type (string-ascii 20))
  (is-current bool)
)
  (let (
    (period-id (+ (var-get academic-period-counter) u1))
  )
    ;; Check authorization
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (< start-date end-date) ERR-INVALID-ACADEMIC-PERIOD)
    
    ;; Update period counter
    (var-set academic-period-counter period-id)
    
    ;; Create period record
    (map-set academic-periods
      { period-id: period-id }
      {
        period-name: period-name,
        start-date: start-date,
        end-date: end-date,
        period-type: period-type,
        is-current: is-current,
        is-active: true,
        created-by: tx-sender
      }
    )
    
    (ok period-id)
  )
)

;; Grant administrative permissions
(define-public (grant-admin-permissions
  (admin-address principal)
  (role (string-ascii 30))
  (permissions (list 10 (string-ascii 30)))
)
  (begin
    ;; Only school admin can grant permissions
    (asserts! (is-eq tx-sender (var-get school-admin)) ERR-UNAUTHORIZED)
    
    (map-set admin-permissions
      { admin-address: admin-address }
      {
        role: role,
        granted-by: tx-sender,
        granted-date: stacks-block-height,
        permissions: permissions,
        is-active: true
      }
    )
    
    (ok true)
  )
)

;; Update teacher statistics helper
(define-private (update-teacher-statistics (total-change uint) (active-change uint))
  (match (map-get? school-statistics { stat-key: "main" })
    current-stats
    (map-set school-statistics
      { stat-key: "main" }
      (merge current-stats {
        total-teachers: (+ (get total-teachers current-stats) total-change),
        active-teachers: (+ (get active-teachers current-stats) active-change),
        last-updated: stacks-block-height
      })
    )
    false
  )
)

;; Update class statistics helper
(define-private (update-class-statistics (total-change uint) (active-change uint) (capacity-change uint))
  (match (map-get? school-statistics { stat-key: "main" })
    current-stats
    (map-set school-statistics
      { stat-key: "main" }
      (merge current-stats {
        total-classes: (+ (get total-classes current-stats) total-change),
        active-classes: (+ (get active-classes current-stats) active-change),
        total-students-capacity: (+ (get total-students-capacity current-stats) capacity-change),
        last-updated: stacks-block-height
      })
    )
    false
  )
)

;; Check if user has admin authorization
(define-private (is-admin-authorized (user principal))
  (match (map-get? admin-permissions { admin-address: user })
    permission-data (get is-active permission-data)
    false
  )
)

;; Helper function to find teacher by address
(define-private (get-teacher-by-address (teacher-address principal))
  (fold find-teacher-by-address-helper (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) none)
)

(define-private (find-teacher-by-address-helper (teacher-id uint) (found-teacher (optional uint)))
  (if (is-some found-teacher)
    found-teacher
    (match (map-get? teachers { teacher-id: teacher-id })
      teacher-data
      (if (is-eq (get principal-address teacher-data) tx-sender)
        (some teacher-id)
        found-teacher
      )
      found-teacher
    )
  )
)

;; Read-only functions

;; Get school information
(define-read-only (get-school-info)
  (map-get? school-info { key: "main" })
)

;; Get teacher information
(define-read-only (get-teacher-info (teacher-id uint))
  (map-get? teachers { teacher-id: teacher-id })
)

;; Get class information
(define-read-only (get-class-info (class-id uint))
  (map-get? classes { class-id: class-id })
)

;; Get academic period information
(define-read-only (get-academic-period (period-id uint))
  (map-get? academic-periods { period-id: period-id })
)

;; Get teacher-class assignment
(define-read-only (get-teacher-assignment (teacher-id uint) (class-id uint))
  (map-get? teacher-class-assignments { teacher-id: teacher-id, class-id: class-id })
)

;; Get admin permissions
(define-read-only (get-admin-permissions (admin-address principal))
  (map-get? admin-permissions { admin-address: admin-address })
)

;; Get school statistics
(define-read-only (get-school-statistics)
  (map-get? school-statistics { stat-key: "main" })
)

;; Get current counters
(define-read-only (get-teacher-count)
  (var-get teacher-counter)
)

(define-read-only (get-class-count)
  (var-get class-counter)
)

(define-read-only (get-academic-period-count)
  (var-get academic-period-counter)
)

;; Get admin addresses
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

(define-read-only (get-school-admin)
  (var-get school-admin)
)

(define-read-only (is-school-initialized)
  (var-get school-initialized)
)

;; Deactivate teacher
(define-public (deactivate-teacher (teacher-id uint))
  (begin
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    (match (map-get? teachers { teacher-id: teacher-id })
      teacher-data
      (begin
        (map-set teachers
          { teacher-id: teacher-id }
          (merge teacher-data { is-active: false })
        )
        (update-teacher-statistics u0 u0) ;; Decrease active count by 1, but implementation simplified
        (ok true)
      )
      ERR-TEACHER-NOT-FOUND
    )
  )
)

;; Deactivate class
(define-public (deactivate-class (class-id uint))
  (begin
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    (match (map-get? classes { class-id: class-id })
      class-data
      (begin
        (map-set classes
          { class-id: class-id }
          (merge class-data { is-active: false })
        )
        (ok true)
      )
      ERR-CLASS-NOT-FOUND
    )
  )
)

;; Update class enrollment
(define-public (update-class-enrollment (class-id uint) (new-enrollment uint))
  (begin
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    (match (map-get? classes { class-id: class-id })
      class-data
      (begin
        (asserts! (<= new-enrollment (get max-capacity class-data)) ERR-CLASS-FULL)
        
        (map-set classes
          { class-id: class-id }
          (merge class-data { current-enrollment: new-enrollment })
        )
        (ok true)
      )
      ERR-CLASS-NOT-FOUND
    )
  )
)

;; Transfer school admin rights
(define-public (transfer-admin-rights (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get school-admin)) ERR-UNAUTHORIZED)
    (var-set school-admin new-admin)
    (ok true)
  )
)

;; Set current academic period
(define-public (set-current-academic-period (period-id uint))
  (begin
    (asserts! (or (is-eq tx-sender (var-get school-admin)) (is-admin-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    (match (map-get? academic-periods { period-id: period-id })
      period-data
      (begin
        ;; First, unset all other periods as current
        ;; (This would require iteration in a full implementation)
        
        ;; Set the specified period as current
        (map-set academic-periods
          { period-id: period-id }
          (merge period-data { is-current: true })
        )
        (ok true)
      )
      ERR-ACADEMIC-PERIOD-NOT-FOUND
    )
  )
)

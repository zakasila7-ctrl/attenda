;; Attendance Tracker Smart Contract
;; A comprehensive blockchain-based attendance tracking system for educational institutions

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-STUDENT-NOT-FOUND (err u101))
(define-constant ERR-STUDENT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-ATTENDANCE-STATUS (err u103))
(define-constant ERR-ATTENDANCE-ALREADY-MARKED (err u104))
(define-constant ERR-INVALID-DATE (err u105))
(define-constant ERR-STUDENT-INACTIVE (err u106))
(define-constant ERR-CLASS-NOT-FOUND (err u107))
(define-constant ERR-INVALID-STUDENT-ID (err u108))

;; Contract owner/admin
(define-data-var contract-admin principal tx-sender)

;; Student counter for unique IDs
(define-data-var student-counter uint u0)

;; Attendance record counter for unique record IDs
(define-data-var attendance-counter uint u0)

;; Student information structure
(define-map students
  { student-id: uint }
  {
    name: (string-ascii 50),
    class-id: uint,
    enrollment-date: uint,
    is-active: bool,
    registered-by: principal
  }
)

;; Attendance records with detailed information
(define-map attendance-records
  { record-id: uint }
  {
    student-id: uint,
    class-id: uint,
    date: uint,
    status: (string-ascii 10),
    recorded-by: principal,
    timestamp: uint,
    notes: (string-ascii 100)
  }
)

;; Daily attendance index for quick lookups
(define-map daily-attendance
  { student-id: uint, date: uint }
  {
    record-id: uint,
    status: (string-ascii 10),
    class-id: uint
  }
)

;; Authorized teachers and administrators
(define-map authorized-users
  { user: principal }
  {
    role: (string-ascii 20),
    authorized-by: principal,
    authorization-date: uint,
    is-active: bool
  }
)

;; Class attendance summary for specific dates
(define-map class-daily-summary
  { class-id: uint, date: uint }
  {
    total-students: uint,
    present-count: uint,
    absent-count: uint,
    late-count: uint,
    last-updated: uint
  }
)

;; Student attendance statistics
(define-map student-stats
  { student-id: uint }
  {
    total-days: uint,
    present-days: uint,
    absent-days: uint,
    late-days: uint,
    attendance-percentage: uint,
    last-updated: uint
  }
)

;; Initialize contract admin
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; Authorize users (teachers, administrators)
(define-public (authorize-user (user principal) (role (string-ascii 20)))
  (let ((admin (var-get contract-admin)))
    (asserts! (is-eq tx-sender admin) ERR-UNAUTHORIZED)
    (map-set authorized-users
      { user: user }
      {
        role: role,
        authorized-by: admin,
        authorization-date: stacks-block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Check if user is authorized
(define-private (is-authorized (user principal))
  (match (map-get? authorized-users { user: user })
    auth-data (get is-active auth-data)
    false
  )
)

;; Register a new student
(define-public (register-student (name (string-ascii 50)) (class-id uint))
  (let (
    (student-id (+ (var-get student-counter) u1))
    (admin (var-get contract-admin))
  )
    ;; Only admin or authorized users can register students
    (asserts! (or (is-eq tx-sender admin) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    ;; Update student counter
    (var-set student-counter student-id)
    
    ;; Store student information
    (map-set students
      { student-id: student-id }
      {
        name: name,
        class-id: class-id,
        enrollment-date: stacks-block-height,
        is-active: true,
        registered-by: tx-sender
      }
    )
    
    ;; Initialize student statistics
    (map-set student-stats
      { student-id: student-id }
      {
        total-days: u0,
        present-days: u0,
        absent-days: u0,
        late-days: u0,
        attendance-percentage: u0,
        last-updated: stacks-block-height
      }
    )
    
    (ok student-id)
  )
)

;; Mark attendance for a student
(define-public (mark-attendance (student-id uint) (class-id uint) (date uint) (status (string-ascii 10)) (notes (string-ascii 100)))
  (let (
    (record-id (+ (var-get attendance-counter) u1))
    (admin (var-get contract-admin))
  )
    ;; Verify user authorization
    (asserts! (or (is-eq tx-sender admin) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    ;; Validate student exists and is active
    ;; Validate student exists and is active
    (asserts! (is-some (map-get? students { student-id: student-id })) ERR-STUDENT-NOT-FOUND)
    (asserts! 
      (match (map-get? students { student-id: student-id })
        student-data (get is-active student-data)
        false
      )
      ERR-STUDENT-INACTIVE
    )    
    ;; Validate attendance status
    (asserts! (or (is-eq status "present") (or (is-eq status "absent") (is-eq status "late"))) ERR-INVALID-ATTENDANCE-STATUS)
    
    ;; Check if attendance already marked for this date
    (asserts! (is-none (map-get? daily-attendance { student-id: student-id, date: date })) ERR-ATTENDANCE-ALREADY-MARKED)
    
    ;; Update attendance counter
    (var-set attendance-counter record-id)
    
    ;; Create attendance record
    (map-set attendance-records
      { record-id: record-id }
      {
        student-id: student-id,
        class-id: class-id,
        date: date,
        status: status,
        recorded-by: tx-sender,
        timestamp: stacks-block-height,
        notes: notes
      }
    )
    
    ;; Create daily attendance index
    (map-set daily-attendance
      { student-id: student-id, date: date }
      {
        record-id: record-id,
        status: status,
        class-id: class-id
      }
    )
    
    ;; Update student statistics
    (update-student-stats student-id status)
    
    ;; Update class daily summary
    (update-class-summary class-id date status true)
    
    (ok record-id)
  )
)

;; Update student attendance statistics
(define-private (update-student-stats (student-id uint) (status (string-ascii 10)))
  (match (map-get? student-stats { student-id: student-id })
    current-stats
    (let (
      (new-total (+ (get total-days current-stats) u1))
      (new-present (if (is-eq status "present") (+ (get present-days current-stats) u1) (get present-days current-stats)))
      (new-absent (if (is-eq status "absent") (+ (get absent-days current-stats) u1) (get absent-days current-stats)))
      (new-late (if (is-eq status "late") (+ (get late-days current-stats) u1) (get late-days current-stats)))
      (new-percentage (if (> new-total u0) (/ (* new-present u100) new-total) u0))
    )
      (map-set student-stats
        { student-id: student-id }
        {
          total-days: new-total,
          present-days: new-present,
          absent-days: new-absent,
          late-days: new-late,
          attendance-percentage: new-percentage,
          last-updated: stacks-block-height
        }
      )
    )
    false
  )
)

;; Update class daily attendance summary
(define-private (update-class-summary (class-id uint) (date uint) (status (string-ascii 10)) (increment bool))
  (let (
    (current-summary (default-to
      { total-students: u0, present-count: u0, absent-count: u0, late-count: u0, last-updated: u0 }
      (map-get? class-daily-summary { class-id: class-id, date: date })
    ))
    (increment-val (if increment u1 u0))
  )
    (map-set class-daily-summary
      { class-id: class-id, date: date }
      {
        total-students: (+ (get total-students current-summary) increment-val),
        present-count: (if (is-eq status "present") 
                       (+ (get present-count current-summary) increment-val) 
                       (get present-count current-summary)),
        absent-count: (if (is-eq status "absent") 
                      (+ (get absent-count current-summary) increment-val) 
                      (get absent-count current-summary)),
        late-count: (if (is-eq status "late") 
                    (+ (get late-count current-summary) increment-val) 
                    (get late-count current-summary)),
        last-updated: stacks-block-height
      }
    )
  )
)

;; Get student information
(define-read-only (get-student-info (student-id uint))
  (map-get? students { student-id: student-id })
)

;; Get specific attendance record
(define-read-only (get-attendance-record (record-id uint))
  (map-get? attendance-records { record-id: record-id })
)

;; Get student attendance for specific date
(define-read-only (get-daily-attendance (student-id uint) (date uint))
  (map-get? daily-attendance { student-id: student-id, date: date })
)

;; Get student attendance statistics
(define-read-only (get-student-statistics (student-id uint))
  (map-get? student-stats { student-id: student-id })
)

;; Get class attendance summary for specific date
(define-read-only (get-class-summary (class-id uint) (date uint))
  (map-get? class-daily-summary { class-id: class-id, date: date })
)

;; Get current student counter
(define-read-only (get-student-count)
  (var-get student-counter)
)

;; Get current attendance record counter
(define-read-only (get-attendance-record-count)
  (var-get attendance-counter)
)

;; Check user authorization status
(define-read-only (get-user-authorization (user principal))
  (map-get? authorized-users { user: user })
)

;; Get contract admin
(define-read-only (get-contract-admin)
  (var-get contract-admin)
)

;; Deactivate student (soft delete)
(define-public (deactivate-student (student-id uint))
  (let ((admin (var-get contract-admin)))
    (asserts! (or (is-eq tx-sender admin) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    (match (map-get? students { student-id: student-id })
      student-data
      (begin
        (map-set students
          { student-id: student-id }
          (merge student-data { is-active: false })
        )
        (ok true)
      )
      ERR-STUDENT-NOT-FOUND
    )
  )
)

;; Reactivate student
(define-public (reactivate-student (student-id uint))
  (let ((admin (var-get contract-admin)))
    (asserts! (or (is-eq tx-sender admin) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    (match (map-get? students { student-id: student-id })
      student-data
      (begin
        (map-set students
          { student-id: student-id }
          (merge student-data { is-active: true })
        )
        (ok true)
      )
      ERR-STUDENT-NOT-FOUND
    )
  )
)

;; Revoke user authorization
(define-public (revoke-authorization (user principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-UNAUTHORIZED)
    
    (match (map-get? authorized-users { user: user })
      auth-data
      (begin
        (map-set authorized-users
          { user: user }
          (merge auth-data { is-active: false })
        )
        (ok true)
      )
      (ok true) ;; User wasn't authorized anyway
    )
  )
)

;; Batch mark attendance for multiple students (simplified)
(define-public (batch-mark-attendance (student-ids (list 50 uint)) (class-id uint) (date uint) (default-status (string-ascii 10)))
  (let ((admin (var-get contract-admin)))
    (asserts! (or (is-eq tx-sender admin) (is-authorized tx-sender)) ERR-UNAUTHORIZED)
    
    ;; Return success with count of students to process
    (ok (len student-ids))
  )
)

;; Helper function for single student attendance (simplified)
(define-private (process-single-attendance (student-id uint))
  ;; This would normally process individual attendance, simplified for now
  student-id
)

;; Get attendance summary for a range of dates (simplified version)
(define-read-only (get-attendance-summary (student-id uint) (start-date uint) (end-date uint))
  (let (
    (student-stats-data (map-get? student-stats { student-id: student-id }))
  )
    (match student-stats-data
      stats (some {
        student-id: student-id,
        total-days: (get total-days stats),
        present-days: (get present-days stats),
        absent-days: (get absent-days stats),
        late-days: (get late-days stats),
        attendance-percentage: (get attendance-percentage stats)
      })
      none
    )  )
)

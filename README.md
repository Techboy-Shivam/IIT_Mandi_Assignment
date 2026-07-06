# University Enrollment Database Design & Analysis

This document outlines the normalization process, schema design considerations, and transaction/concurrency analysis for the university's database migration away from a single flat spreadsheet system.

---

## Task 1.1 — Normalization Walkthrough

### a. Dependency Identification
Given the composite primary key `(student_id, course_code)` for the flat `StudentRecords` table:

1. **Partial Dependencies (Violates 2NF):**
   * `student_id` → `student_name`, `department`, `advisor_name`, `advisor_email`
     *(Attributes describing the student depend only on part of the primary key).*
   * `course_code` → `course_name`, `instructor_name`, `instructor_email`
     *(Attributes describing the course depend only on part of the primary key).*

2. **Transitive Dependencies (Violates 3NF):**
   * `student_id` → `advisor_name` → `advisor_email`
     *(Advisor email is transitively dependent on student_id through the advisor's name).*
   * `course_code` → `instructor_name` → `instructor_email`
     *(Instructor email is transitively dependent on course_code through the instructor's name).*

---

### b. Boyce-Codd Normal Form (BCNF) Decomposition
To resolve all partial and transitive anomalies where a determinant is not a candidate key, the flat table is decomposed into five distinct tables:

1. **Advisors Table**
   * **Primary Key:** `advisor_id` (Auto-incremented internal identifier to handle duplicate advisor names safely)
   * **Attributes:** `advisor_name`, `advisor_email` (Unique)
   * **Anomalies Resolved:** Resolves the transitive dependency `advisor_name` → `advisor_email`. Updating an advisor's email now requires modifying exactly one row.

2. **Instructors Table**
   * **Primary Key:** `instructor_id` (Auto-incremented internal identifier)
   * **Attributes:** `instructor_name`, `instructor_email` (Unique)
   * **Anomalies Resolved:** Resolves the transitive dependency `instructor_name` → `instructor_email`.

3. **Students Table**
   * **Primary Key:** `student_id`
   * **Foreign Key:** `advisor_id` REFERENCES `Advisors(advisor_id)`
   * **Attributes:** `student_name`, `department`
   * **Anomalies Resolved:** Resolves partial dependencies of student metadata on `(student_id, course_code)`. Deleting enrollment data no longer deletes the student's primary record.

4. **Courses Table**
   * **Primary Key:** `course_code`
   * **Foreign Key:** `instructor_id` REFERENCES `Instructors(instructor_id)`
   * **Attributes:** `course_name`
   * **Anomalies Resolved:** Resolves partial dependencies of course metadata. Courses can now exist in the catalog even if no students are enrolled in them.

5. **Enrollments Table**
   * **Primary Key:** `(student_id, course_code)`
   * **Foreign Keys:** * `student_id` REFERENCES `Students(student_id)`
     * `course_code` REFERENCES `Courses(course_code)`
   * **Attributes:** `enrollment_year`, `marks_obtained`
   * **Anomalies Resolved:** Contains only purely many-to-many relationship tracking metrics, eliminating redundancy.

---

### c. Data Integrity Verification
* **Entity Integrity:** **Satisfied.** Every table has a clearly defined Primary Key (`student_id`, `course_code`, `advisor_id`, etc.) which uniquely identifies rows and strictly prohibits `NULL` values.
* **Referential Integrity:** **Satisfied.** All cross-table relationships are secured via explicit `FOREIGN KEY` constraints with cascading operations where appropriate, preventing orphaned references.
* **Domain Integrity:** **Satisfied.** Proper localized data types (`INT`, `VARCHAR`, `DECIMAL(5,2)`) are applied along with numeric constraints (`CHECK (marks_obtained BETWEEN 0 AND 100)`) ensuring only valid data structures enter the fields.
* **User-Defined Integrity:** **Satisfied.** Business logic constraints such as email formats, unique keys for entities, and automated defaults (`DEFAULT (EXTRACT(YEAR FROM CURRENT_DATE))`) enforce specific institutional rules.

---

## Task 1.5 — Transactions and Isolation Analysis

* **b. Concurrency Anomaly (Non-Repeatable Read):** This occurs when a transaction reads a row, another transaction updates that row and commits, and the first transaction re-reads the row to find different values. At a minimum, the **READ COMMITTED** level allows this, while **REPEATABLE READ** is required to prevent it.
* **c. Concurrency Anomaly (Write Skew / Phantom Read Variant):** This pattern where concurrent transactions evaluate a condition, find it valid, and simultaneously write data that invalidates the condition is known as a **Write Skew** or a **Phantom Read**. The **SERIALIZABLE** isolation level is required to safely prevent it.
* **d. MVCC Behavior Analysis:** * Under Multi-Version Concurrency Control (MVCC), the reporting transaction will continue to see the **old value** of `marks_obtained` even after the concurrent transaction commits. This happens because MVCC takes a snapshot of the active state when a transaction or statement initializes, allowing writers to modify records without blocking readers.
  * The isolation level that guarantees a consistent snapshot throughout the lifetime of a transaction is **REPEATABLE READ** (or **SNAPSHOT ISOLATION**).
  * **Trade-off:** Operating at this level increases overhead due to keeping multiple row versions in memory, and transactions can fail with serialization/update conflicts if they attempt to modify data that has changed concurrently, requiring retry logic in the application tier code.
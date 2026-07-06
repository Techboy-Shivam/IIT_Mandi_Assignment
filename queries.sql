-- ============================================================================
-- Task 1.3 — Data Manipulation (DML)
-- ============================================================================

-- a. Insert core seed data into normalized structures
INSERT INTO Advisors (advisor_name, advisor_email) VALUES 
('Dr. Alice Smith', 'alice.smith@university.edu'),
('Dr. Bob Jones', 'bob.jones@university.edu');

INSERT INTO Instructors (instructor_name, instructor_email) VALUES 
('Prof. Charlie Brown', 'charlie.brown@university.edu'),
('Prof. Diana Prince', 'diana.prince@university.edu');

INSERT INTO Students (student_id, student_name, department, advisor_id) VALUES 
(1001, 'John Doe', 'Computer Science', 1),
(1002, 'Jane Smith', 'Computer Science', 1),
(1003, 'Alan Turing', 'Mathematics', 2);

INSERT INTO Courses (course_code, course_name, instructor_id) VALUES 
('CS101', 'Introduction to CS', 1),
('CS202', 'Data Structures', 1),
('CS303', 'Databases', 2);

INSERT INTO Enrollments (student_id, course_code, enrollment_year, marks_obtained) VALUES 
(1001, 'CS101', 2024, 85.00),
(1001, 'CS202', 2025, 32.00),
(1002, 'CS101', 2024, 72.50),
(1003, 'CS303', 2025, 95.00);

-- b. Update instructor email addressing exactly one row via primary key
UPDATE Instructors 
SET instructor_email = 'charlie.b@university.edu' 
WHERE instructor_id = 1;

-- c. Delete enrollment records where marks are below 35 cleanly
DELETE FROM Enrollments 
WHERE marks_obtained < 35.00;

-- d. Safe bulk wipe execution inside transaction logs
/*
   EXPLANATION:
   DELETE is a DML command that logs operations individually, allowing full compliance with 
   BEGIN/ROLLBACK mechanics across all major database instances. Conversely, TRUNCATE behaves 
   as an implicit DDL commit command in engines like MySQL, breaking transactional boundaries 
   and making operations permanent immediately without structural rollback safety. 
*/
DELETE FROM StudentRecords;


-- ============================================================================
-- Task 1.4 — Advanced Querying
-- ============================================================================

-- a. IN operator filter
SELECT s.student_name, c.course_name 
FROM Enrollments e
JOIN Students s ON e.student_id = s.student_id
JOIN Courses c ON e.course_code = c.course_code
WHERE c.course_code IN ('CS101', 'CS202', 'CS303');

-- b. BETWEEN and IS NOT NULL filter
SELECT s.student_name, e.marks_obtained
FROM Enrollments e
JOIN Students s ON e.student_id = s.student_id
JOIN Advisors a ON s.advisor_id = a.advisor_id
WHERE e.marks_obtained BETWEEN 60 AND 85 
  AND a.advisor_email IS NOT NULL;

-- c. GROUP BY and HAVING clauses aggregation
SELECT s.department,
       AVG(e.marks_obtained) AS avg_marks,
       MIN(e.marks_obtained) AS min_marks,
       MAX(e.marks_obtained) AS max_marks
FROM Enrollments e
JOIN Students s ON e.student_id = s.student_id
GROUP BY s.department
HAVING AVG(e.marks_obtained) > 55;

-- d. INNER JOIN vs LEFT JOIN comparison
-- Query 1: Inner Join
SELECT s.student_name, c.course_name, e.marks_obtained
FROM Students s
INNER JOIN Enrollments e ON s.student_id = e.student_id
INNER JOIN Courses c ON e.course_code = c.course_code;

-- Query 2: Left Join preserving un-enrolled students
SELECT s.student_name, c.course_name, e.marks_obtained
FROM Students s
LEFT JOIN Enrollments e ON s.student_id = e.student_id
LEFT JOIN Courses c ON e.course_code = c.course_code;

-- e. Correlated subquery for above average performance departmentally
SELECT s.student_name, e.marks_obtained
FROM Enrollments e
JOIN Students s ON e.student_id = s.student_id
WHERE e.marks_obtained > (
    SELECT AVG(e2.marks_obtained)
    FROM Enrollments e2
    JOIN Students s2 ON e2.student_id = s2.student_id
    WHERE s2.department = s.department
);

-- f. EXCEPT set operation tracking 2024 entries vs 2025 dropouts
SELECT student_id FROM Enrollments WHERE enrollment_year = 2024
EXCEPT
SELECT student_id FROM Enrollments WHERE enrollment_year = 2025;

-- g. Correlated subquery isolating second-highest department scores
SELECT s.student_name, e.marks_obtained, s.department
FROM Enrollments e
JOIN Students s ON e.student_id = s.student_id
WHERE 1 = (
    SELECT COUNT(DISTINCT e2.marks_obtained)
    FROM Enrollments e2
    JOIN Students s2 ON e2.student_id = s2.student_id
    WHERE s2.department = s.department 
      AND e2.marks_obtained > e.marks_obtained
) AND (
    SELECT COUNT(DISTINCT s3.student_id)
    FROM Students s3
    WHERE s3.department = s.department
) > 1;

-- h. Side-by-side Analytical Window Functions tracking
SELECT s.department, s.student_name, e.marks_obtained,
       ROW_NUMBER() OVER (PARTITION BY s.department ORDER BY e.marks_obtained DESC) AS row_num,
       RANK() OVER (PARTITION BY s.department ORDER BY e.marks_obtained DESC) AS rnk,
       DENSE_RANK() OVER (PARTITION BY s.department ORDER BY e.marks_obtained DESC) AS dns_rnk
FROM Enrollments e
JOIN Students s ON e.student_id = s.student_id;


-- ============================================================================
-- Task 1.5a — Transaction Handling Control Logic
-- ============================================================================

-- Programmatic SQL transaction switching a student's course path safely
BEGIN;

-- 1. Remove targeted historical record entry
DELETE FROM Enrollments 
WHERE student_id = 1001 AND course_code = 'CS101';

-- 2. Insert new routing mapping entry 
INSERT INTO Enrollments (student_id, course_code, enrollment_year, marks_obtained)
VALUES (1001, 'CS404', 2026, NULL);

-- Finalize if steps execute error-free. 
-- Note: If step 2 breaks key constraints, database clients execute explicit ROLLBACK;
COMMIT;
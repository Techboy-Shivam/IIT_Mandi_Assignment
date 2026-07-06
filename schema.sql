-- PostgreSQL / Standard SQL Syntax Compliant Schema Script

-- 1. Create Lookup tables first to satisfy foreign key dependencies
CREATE TABLE Advisors (
    advisor_id SERIAL PRIMARY KEY,
    advisor_name VARCHAR(100) NOT NULL,
    advisor_email VARCHAR(150) UNIQUE NOT NULL
);

CREATE TABLE Instructors (
    instructor_id SERIAL PRIMARY KEY,
    instructor_name VARCHAR(100) NOT NULL,
    instructor_email VARCHAR(150) UNIQUE NOT NULL
);

-- 2. Create Master entity tables
CREATE TABLE Students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    department VARCHAR(100) NOT NULL,
    advisor_id INT,
    CONSTRAINT fk_student_advisor FOREIGN KEY (advisor_id) REFERENCES Advisors(advisor_id) ON DELETE SET NULL
);

CREATE TABLE Courses (
    course_code VARCHAR(20) PRIMARY KEY,
    course_name VARCHAR(150) NOT NULL,
    instructor_id INT,
    CONSTRAINT fk_course_instructor FOREIGN KEY (instructor_id) REFERENCES Instructors(instructor_id) ON DELETE SET NULL
);

-- 3. Create Bridge table capturing the relationship
CREATE TABLE Enrollments (
    student_id INT,
    course_code VARCHAR(20),
    enrollment_year INT DEFAULT EXTRACT(YEAR FROM CURRENT_DATE),
    marks_obtained DECIMAL(5, 2),
    PRIMARY KEY (student_id, course_code),
    CONSTRAINT fk_enrollment_student FOREIGN KEY (student_id) REFERENCES Students(student_id) ON DELETE CASCADE,
    CONSTRAINT fk_enrollment_course FOREIGN KEY (course_code) REFERENCES Courses(course_code) ON DELETE CASCADE,
    CONSTRAINT chk_marks CHECK (marks_obtained BETWEEN 0 AND 100)
);

-- Legacy Flat table for archival/removal demonstration purposes
CREATE TABLE StudentRecords (
    student_id INT,
    student_name VARCHAR(100),
    department VARCHAR(100),
    advisor_name VARCHAR(100),
    advisor_email VARCHAR(150),
    course_code VARCHAR(20),
    course_name VARCHAR(150),
    instructor_name VARCHAR(100),
    instructor_email VARCHAR(150),
    enrollment_year INT,
    marks_obtained DECIMAL(5, 2)
);
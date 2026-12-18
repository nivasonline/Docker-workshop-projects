-- ==============================================================================
-- Database Initialization Script (runs automatically on first container boot)
-- ==============================================================================
-- How Docker uses this file:
--   Mounted into MySQL at /docker-entrypoint-initdb.d/init.sql.
--   MySQL runs scripts in /docker-entrypoint-initdb.d/ ONLY when the data
--   volume (mysql-data) is brand new and empty.
--
-- Note:
--   If you change MYSQL_DATABASE in .env, update the database name below too.
-- ==============================================================================

CREATE DATABASE IF NOT EXISTS college
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE college;

-- Create the students table with an auto-incrementing primary key
CREATE TABLE IF NOT EXISTS students (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    branch VARCHAR(100) NOT NULL,
    age INT NOT NULL CHECK (age > 0 AND age < 150),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample student records (INSERT IGNORE prevents duplicate errors if re-run)
INSERT IGNORE INTO students (name, email, branch, age) VALUES
    ('Aarav Sharma', 'aarav.sharma@college.edu', 'Computer Science', 20),
    ('Priya Patel', 'priya.patel@college.edu', 'Information Technology', 21),
    ('Rohan Verma', 'rohan.verma@college.edu', 'Electronics and Communication', 19),
    ('Sneha Nair', 'sneha.nair@college.edu', 'Mechanical Engineering', 22),
    ('Kabir Mehta', 'kabir.mehta@college.edu', 'Civil Engineering', 20),
    ('Ananya Gupta', 'ananya.gupta@college.edu', 'Artificial Intelligence', 21);

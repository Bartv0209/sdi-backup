-- SDI-Cloud Portfolio 2 - Lesson 8
-- MySQL initialization script

CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS containers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    container_name VARCHAR(100) NOT NULL,
    node VARCHAR(50) NOT NULL,
    ip_address VARCHAR(15),
    status VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample data
INSERT INTO users (username, email) VALUES 
    ('admin', 'admin@sdi-cloud.local'),
    ('student', 'student@sdi-cloud.local'),
    ('teacher', 'teacher@sdi-cloud.local');

INSERT INTO containers (container_name, node, ip_address, status) VALUES 
    ('docker-pve1', 'pve1', '10.24.27.150', 'running'),
    ('docker-pve2', 'pve2', '10.24.27.151', 'running'),
    ('docker-pve3', 'pve3', '10.24.27.152', 'running');

-- Create view
CREATE VIEW container_overview AS
SELECT 
    c.container_name,
    c.node,
    c.ip_address,
    c.status,
    c.created_at
FROM containers c
ORDER BY c.node;

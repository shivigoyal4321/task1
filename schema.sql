CREATE TABLE applications (
    application_id  BIGSERIAL PRIMARY KEY,
    student_id      VARCHAR(50) NOT NULL,
    job_id          VARCHAR(50) NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'SUBMITTED',
    submission_time TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  
    CONSTRAINT unique_student_job UNIQUE (student_id, job_id)
);

CREATE INDEX idx_applications_job_time
    ON applications (job_id, submission_time DESC);

INSERT INTO applications (student_id, job_id, status)
VALUES ('STU-1024', 'JOB-204', 'SUBMITTED')
ON CONFLICT (student_id, job_id) DO NOTHING;

SELECT application_id, student_id, job_id, status, submission_time
FROM applications
WHERE job_id = 'JOB-204'
ORDER BY submission_time DESC
LIMIT 20;

/*
===========================================================
PROJECT: Hospital Operations & Patient Analytics
DATABASE: PostgreSQL
AUTHOR: Shanth Kumar
===========================================================

DESCRIPTION:
This project transforms a raw healthcare dataset into a
normalized relational PostgreSQL database and performs
hospital operations and patient analytics.

TABLES:
1. hospital_raw
2. patients
3. doctors
4. hospital
5. medical_conditions
6. admission_types
7. admissions
8. billing

ANALYSIS:
- Patient demographics
- Hospital admissions
- Medical conditions
- Billing analysis
- Doctor ranking
- Hospital revenue
- Monthly admission trends
- High-value patients
- Hospital performance
===========================================================
*/




-- creation of tble for raw data

CREATE TABLE hospital_raw (
    name VARCHAR(100),
    age INT,
    gender VARCHAR(20),
    blood_type VARCHAR(10),
    medical_condition VARCHAR(100),
    date_of_admission DATE,
    doctor VARCHAR(100),
    hospital VARCHAR(150),
    insurance_provider VARCHAR(100),
    billing_amount NUMERIC(12,2),
    room_number INT,
    admission_type VARCHAR(50),
    discharge_date DATE,
    medication VARCHAR(100),
    test_results VARCHAR(100)
);


-- create patients table

CREATE TABLE patients (
    patient_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    age INT,
    gender VARCHAR(20),
    blood_type VARCHAR(10)
);


-- data insertion into patients table

INSERT INTO patients (name, age, gender, blood_type)
SELECT DISTINCT
    name,
    age,
    gender,
    blood_type
FROM hospital_raw;

SELECT * FROM patients;


-- create doctors table

CREATE TABLE doctors(

doctor_id SERIAL PRIMARY KEY,
doctor_name VARCHAR(100) UNIQUE
);


-- insert data into doctors table

INSERT INTO doctors (doctor_name)
SELECT DISTINCT doctor
FROM hospital_raw
WHERE doctor IS NOT NULL;

SELECT * FROM doctors;


-- create hospital table

CREATE TABLE hospital(
hospital_id SERIAL PRIMARY KEY,
hospital_name VARCHAR(100) UNIQUE
);

-- insert data into hospital table

INSERT INTO hospital (hospital_name)
SELECT DISTINCT hospital
FROM hospital_raw;

SELECT * FROM hospital;

-- create medical condition table

CREATE TABLE medical_conditions (
    condition_id SERIAL PRIMARY KEY,
    condition_name VARCHAR(100) UNIQUE
);

-- insert data into medical condition table

INSERT INTO medical_conditions (condition_name)
SELECT DISTINCT medical_condition
FROM hospital_raw
WHERE medical_condition IS NOT NULL;

SELECT * FROM medical_conditions;


-- create admission type table

CREATE TABLE admission_types (
    admission_type_id SERIAL PRIMARY KEY,
    admission_type VARCHAR(50) UNIQUE
);

-- insert data into admission type table

INSERT INTO admission_types (admission_type)
SELECT DISTINCT admission_type
FROM hospital_raw
WHERE admission_type IS NOT NULL;

SELECT * FROM admission_types;

-- creat admission table

CREATE TABLE admissions (
    admission_id SERIAL PRIMARY KEY,
    patient_id INT,
    doctor_id INT,
    hospital_id INT,
    condition_id INT,
    admission_type_id INT,
    date_of_admission DATE,
    discharge_date DATE,
    room_number INT,
    medication VARCHAR(100),
    test_results VARCHAR(100),

    FOREIGN KEY (patient_id)
        REFERENCES patients(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES doctors(doctor_id),

    FOREIGN KEY (hospital_id)
        REFERENCES hospital(hospital_id),

    FOREIGN KEY (condition_id)
        REFERENCES medical_conditions(condition_id),

    FOREIGN KEY (admission_type_id)
        REFERENCES admission_types(admission_type_id)
);


-- insert data into admission table

INSERT INTO admissions (
    patient_id,
    doctor_id,
    hospital_id,
    condition_id,
    admission_type_id,
    date_of_admission,
    discharge_date,
    room_number,
    medication,
    test_results
)
SELECT
    p.patient_id,
    d.doctor_id,
    h.hospital_id,
    mc.condition_id,
    at.admission_type_id,
    r.date_of_admission,
    r.discharge_date,
    r.room_number,
    r.medication,
    r.test_results

FROM hospital_raw r

JOIN patients p
    ON r.name = p.name

JOIN doctors d
    ON r.doctor = d.doctor_name

JOIN hospital h
    ON r.hospital = h.hospital_name

JOIN medical_conditions mc
    ON r.medical_condition = mc.condition_name

JOIN admission_types at
    ON r.admission_type = at.admission_type;


SELECT * FROM admissions;


-- create billing table

CREATE TABLE billing (
    bill_id SERIAL PRIMARY KEY,
    admission_id INT,
    insurance_provider VARCHAR(100),
    billing_amount NUMERIC(12,2),

    FOREIGN KEY (admission_id)
        REFERENCES admissions(admission_id)
);

INSERT INTO billing (
    admission_id,
    insurance_provider,
    billing_amount
)
SELECT
    a.admission_id,
    r.insurance_provider,
    r.billing_amount
FROM hospital_raw r
JOIN admissions a
    ON a.date_of_admission = r.date_of_admission
    AND a.room_number = r.room_number
    AND a.medication = r.medication
    AND a.test_results = r.test_results;

-- tabels

SELECT * FROM patients;
SELECT * FROM doctors;
SELECT * FROM hospital;
SELECT * FROM medical_conditions;
SELECT * FROM admission_types;
SELECT * FROM admissions;
SELECT * FROM billing;


-- 1) Total patients:

SELECT COUNT(name) as total_patients 
FROM patients;

-- 2) patient count by gender:

SELECT gender, COUNT(*) AS patient_count
FROM patients
GROUP BY gender
ORDER BY patient_count;

-- 3) patient by medical conditon

SELECT mc.condition_name,
COUNT(distinct a.patient_id)as patient_count
FROM admissions a
JOIN medical_conditions mc
ON a.condition_id=mc.condition_id
GROUP BY mc.condition_name
ORDER BY patient_count DESC;

-- 4) total admissions:

SELECT COUNT(admission_id) as total_admisions
FROM admissions;

ALTER TABLE admissions
RENAME COLUMN admission_type TO admission_type_id;

-- 5) Admissions by admission type:

SELECT aty.admission_type,
COUNT(a.patient_id) as admission_count
FROM admissions a
JOIN admission_types aty
ON a.admission_type_id=aty.admission_type_id
GROUP BY aty.admission_type
ORDER BY admission_count DESC;

-- 6) Average billing amount:

SELECT AVG(billing_amount) AS avg_billing_amount
FROM billing;

-- 7) Top 10 highest billing amount:

SELECT p.name,
h.hospital_name,
mc.condition_name,
b.billing_amount

FROM patients p

JOIN admissions a
ON p.patient_id=a.patient_id

JOIN hospital h
ON a.hospital_id=h.hospital_id

JOIN medical_conditions mc
ON a.condition_id=mc.condition_id

JOIN billing b
ON a.admission_id=b.admission_id

ORDER BY b.billing_amount DESC
LIMIT 10;

-- 8) patients by hospital

SELECT h.hospital_name,
COUNT(a.patient_id) as number_of_admissions
FROM admissions a
JOIN hospital h
ON a.hospital_id=h.hospital_id
GROUP BY h.hospital_name;

-- 9) avg age of patients

SELECT ROUND(AVG(age),2) as avg_age
FROM patients;

-- 10) length of stay

SELECT 
	p.name,
	a.date_of_admission,
	a.discharge_date, (a.discharge_date-a.date_of_admission) AS length_of_stay
FROM admissions a
JOIN patients p
ON a.patient_id=p.patient_id
ORDER BY length_of_stay DESC;

-- Advanced query
-- 11) doctors by patients

SELECT d.doctor_name, 
	COUNT(a.patient_id) as total_admissions,
	RANK() OVER (ORDER BY COUNT(a.patient_id) DESC) AS admission_rank
FROM admissions a
JOIN doctors d
ON a.doctor_id=d.doctor_id
GROUP BY d.doctor_name
ORDER BY admission_rank;

-- 12) hospital revenue ranking

SELECT h.hospital_name,
SUM(b.billing_amount) as total_revenue,
RANK() OVER (ORDER BY SUM(b.billing_amount) DESC) AS revenue_rank
FROM hospital h
JOIN admissions a
ON a.hospital_id=h.hospital_id

JOIN billing b
ON a.admission_id=b.admission_id
GROUP BY h.hospital_id,h.hospital_name
ORDER BY revenue_rank;

-- 13) monthly admission trend

SELECT TO_CHAR(DATE_TRUNC('month',date_of_admission),'Mon YYYY') AS Month,
COUNT(*) AS total_admissions
FROM admissions
GROUP BY DATE_TRUNC('month',date_of_admission)
ORDER BY DATE_TRUNC('month',date_of_admission);

-- 14) High-Value patients

SELECT p.name,
COUNT(a.admission_id) AS total_admissions,
SUM(b.billing_amount) AS total_billing

FROM patients p
JOIN admissions a
ON p.patient_id=a.patient_id

JOIN billing b
ON a.admission_id=b.admission_id

GROUP BY p.name

HAVING SUM(b.billing_amount)>(
SELECT AVG(billing_amount)
FROM billing
)
ORDER BY total_billing DESC;

-- 15) Hospital performance ranking

SELECT h.hospital_name,
	COUNT(a.admission_id) AS Admissions,
	ROUND(AVG(b.billing_amount),2) AS Avg_billing,
	 ROUND(AVG(a.discharge_date - a.date_of_admission), 2) AS avg_stay,
	RANK() OVER (ORDER BY COUNT(a.admission_id) DESC) AS Revenue_rank

FROM hospital h
JOIN admissions a
ON a.hospital_id=h.hospital_id

JOIN billing b
ON a.admission_id=b.admission_id

GROUP BY h.hospital_name;

BEGIN
    FOR t IN (
        SELECT table_name FROM user_tables 
        WHERE table_name IN (
            'BILLINGS', 'PRESCRIPTIONS', 'MEDICATIONS', 'TESTS', 
            'MEDICALRECORDS', 'APPOINTMENTS', 'INSURANCES', 'PATIENTS', 
            'NURSES', 'DOCTORS', 'STAFF', 'ROOMS', 'DEPARTMENTS', 'HOSPITALS'
        )
    ) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS';
    END LOOP;
END;
/

-- ----------------------------------------------------------------------------
-- SECTION 1: SCHEMA DEFINITION (DDL)
-- ----------------------------------------------------------------------------

-- 1. HOSPITALS
CREATE TABLE Hospitals (
    HospitalID NUMBER PRIMARY KEY,
    HospitalName VARCHAR2(100) UNIQUE NOT NULL,
    Address VARCHAR2(200) NOT NULL,
    PhoneNumber VARCHAR2(15) UNIQUE NOT NULL
);

-- 2. DEPARTMENTS
CREATE TABLE Departments (
    DepartmentID NUMBER PRIMARY KEY,
    HospitalID NUMBER NOT NULL REFERENCES Hospitals(HospitalID),
    DepartmentName VARCHAR2(100) NOT NULL,
    Location VARCHAR2(100),
    CONSTRAINT uq_dept_hospital UNIQUE (HospitalID, DepartmentName)
);

-- 3. ROOMS (Weak Entity dependent on Hospital and Department)
CREATE TABLE Rooms (
    RoomID NUMBER,
    HospitalID NUMBER NOT NULL REFERENCES Hospitals(HospitalID),
    DepartmentID NUMBER NOT NULL REFERENCES Departments(DepartmentID),
    RoomNumber VARCHAR2(10) NOT NULL,
    RoomType VARCHAR2(50) NOT NULL,
    PRIMARY KEY (RoomID, HospitalID, DepartmentID)
);

-- 4. STAFF (Supertype)
CREATE TABLE Staff (
    StaffID NUMBER PRIMARY KEY, 
    HospitalID NUMBER NOT NULL REFERENCES Hospitals(HospitalID), 
    FirstName VARCHAR2(50) NOT NULL, 
    LastName VARCHAR2(50) NOT NULL,
    PhoneNumber VARCHAR2(15) UNIQUE NOT NULL,
    Email VARCHAR2(100) UNIQUE NOT NULL,
    HireDate DATE NOT NULL
);

-- 5. DOCTORS (Subtype of Staff - Disjoint)
CREATE TABLE Doctors (
    DoctorID NUMBER PRIMARY KEY, 
    StaffID NUMBER UNIQUE NOT NULL REFERENCES Staff(StaffID),
    DepartmentID NUMBER NOT NULL REFERENCES Departments(DepartmentID), 
    Specialty VARCHAR2(100) NOT NULL,
    LicenseNumber VARCHAR2(50) UNIQUE NOT NULL
);

-- 6. NURSES (Subtype of Staff - Disjoint)
CREATE TABLE Nurses (
    NurseID NUMBER PRIMARY KEY,
    StaffID NUMBER UNIQUE NOT NULL REFERENCES Staff(StaffID),
    DepartmentID NUMBER NOT NULL REFERENCES Departments(DepartmentID),
    Certification VARCHAR2(100) NOT NULL
);

-- 7. PATIENTS
CREATE TABLE Patients (
    PatientID NUMBER PRIMARY KEY,
    FirstName VARCHAR2(50) NOT NULL,
    LastName VARCHAR2(50) NOT NULL,
    DateOfBirth DATE NOT NULL,
    Gender VARCHAR2(15) CHECK (Gender IN ('Male', 'Female', 'Other', 'Non-Binary')),
    PhoneNumber VARCHAR2(15) UNIQUE NOT NULL,
    Email VARCHAR2(100) UNIQUE,
    Address VARCHAR2(200)
);

-- 8. INSURANCES
CREATE TABLE Insurances (
    InsuranceID NUMBER PRIMARY KEY,
    PatientID NUMBER NOT NULL REFERENCES Patients(PatientID),
    ProviderName VARCHAR2(100) NOT NULL,
    PolicyNumber VARCHAR2(50) UNIQUE NOT NULL,
    CoverageAmount NUMBER(10, 2) CHECK (CoverageAmount >= 0)
);

-- 9. APPOINTMENTS
CREATE TABLE Appointments (
    AppointmentID NUMBER PRIMARY KEY,
    PatientID NUMBER NOT NULL REFERENCES Patients(PatientID),
    DoctorID NUMBER NOT NULL REFERENCES Doctors(DoctorID),
    RoomID NUMBER NOT NULL,
    HospitalID NUMBER NOT NULL,
    DepartmentID NUMBER NOT NULL,
    AppointmentDate DATE NOT NULL,
    AppointmentTime VARCHAR2(10) NOT NULL,
    Status VARCHAR2(50) DEFAULT 'Scheduled' CHECK (Status IN ('Scheduled', 'Completed', 'Canceled', 'Missed')),
    FOREIGN KEY (RoomID, HospitalID, DepartmentID) REFERENCES Rooms(RoomID, HospitalID, DepartmentID)
);

-- 10. MEDICAL RECORDS
CREATE TABLE MedicalRecords (
    RecordID NUMBER PRIMARY KEY,
    PatientID NUMBER NOT NULL REFERENCES Patients(PatientID),
    DoctorID NUMBER NOT NULL REFERENCES Doctors(DoctorID),
    AppointmentID NUMBER NULL REFERENCES Appointments(AppointmentID),
    RecordDate DATE NOT NULL,
    Diagnosis VARCHAR2(200) NOT NULL,
    Treatment VARCHAR2(200)
);

-- 11. TESTS
CREATE TABLE Tests (
    TestID NUMBER PRIMARY KEY,
    PatientID NUMBER NOT NULL REFERENCES Patients(PatientID),
    DoctorID NUMBER NOT NULL REFERENCES Doctors(DoctorID),
    TestName VARCHAR2(100) NOT NULL,
    TestDate DATE NOT NULL,
    Result VARCHAR2(200),
    TestStatus VARCHAR2(50) DEFAULT 'Pending' CHECK (TestStatus IN ('Pending', 'Completed', 'In Progress'))
);

-- 12. MEDICATIONS
CREATE TABLE Medications (
    MedicationID NUMBER PRIMARY KEY,
    MedicationName VARCHAR2(100) UNIQUE NOT NULL,
    Manufacturer VARCHAR2(100),
    Description VARCHAR2(200)
);

-- 13. PRESCRIPTIONS
CREATE TABLE Prescriptions (
    PrescriptionID NUMBER PRIMARY KEY,
    PatientID NUMBER NOT NULL REFERENCES Patients(PatientID),
    DoctorID NUMBER NOT NULL REFERENCES Doctors(DoctorID),
    RecordID NUMBER NOT NULL REFERENCES MedicalRecords(RecordID),
    MedicationID NUMBER NOT NULL REFERENCES Medications(MedicationID),
    Dosage VARCHAR2(50) NOT NULL,
    Frequency VARCHAR2(50) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE
);

-- 14. BILLINGS
CREATE TABLE Billings (
    BillingID NUMBER PRIMARY KEY,
    PatientID NUMBER NOT NULL REFERENCES Patients(PatientID),
    AppointmentID NUMBER NULL REFERENCES Appointments(AppointmentID),
    InsuranceID NUMBER NULL REFERENCES Insurances(InsuranceID),
    BillingDate DATE NOT NULL,
    Amount NUMBER(10, 2) NOT NULL CHECK (Amount >= 0),
    PaymentStatus VARCHAR2(50) DEFAULT 'Unpaid' CHECK (PaymentStatus IN ('Paid', 'Unpaid', 'Partial', 'Pending Insurance'))
);

-- ----------------------------------------------------------------------------
-- SECTION 2: REALISTIC DATASET POPULATION (DML - INSERT)
-- ----------------------------------------------------------------------------

-- 1. HOSPITALS (2 Facilities)
INSERT INTO Hospitals VALUES (1, 'Grand River Medical Center', '100 Michigan St NE, Grand Rapids, MI', '616-555-0100');
INSERT INTO Hospitals VALUES (2, 'Lakeshore Community Hospital', '450 Harbor Dr, Holland, MI', '616-555-0200');

-- 2. DEPARTMENTS (6 Departments across both hospitals)
INSERT INTO Departments VALUES (10, 1, 'Cardiology', 'Building A, Floor 3');
INSERT INTO Departments VALUES (20, 1, 'Neurology', 'Building A, Floor 4');
INSERT INTO Departments VALUES (30, 1, 'Emergency Medicine', 'Building B, Floor 1');
INSERT INTO Departments VALUES (40, 1, 'Pediatrics', 'Building C, Floor 2');
INSERT INTO Departments VALUES (50, 2, 'Orthopedics', 'Main Wing, Floor 2');
INSERT INTO Departments VALUES (60, 2, 'Oncology', 'West Wing, Floor 3');

-- 3. ROOMS (12 Rooms tied to Hospital & Department composite keys)
INSERT INTO Rooms VALUES (1, 1, 10, '301A', 'Cardiac Exam Room');
INSERT INTO Rooms VALUES (2, 1, 10, '302A', 'Echocardiography Lab');
INSERT INTO Rooms VALUES (3, 1, 20, '401A', 'Neurology Consultation');
INSERT INTO Rooms VALUES (4, 1, 20, '402A', 'EEG Monitoring Room');
INSERT INTO Rooms VALUES (5, 1, 30, '101B', 'Trauma Bay 1');
INSERT INTO Rooms VALUES (6, 1, 30, '102B', 'Urgent Care Exam');
INSERT INTO Rooms VALUES (7, 1, 40, '201C', 'Pediatric Exam 1');
INSERT INTO Rooms VALUES (8, 1, 40, '202C', 'Pediatric Exam 2');
INSERT INTO Rooms VALUES (9, 2, 50, '210M', 'Orthopedic Casting Room');
INSERT INTO Rooms VALUES (10, 2, 50, '212M', 'Sports Medicine Exam');
INSERT INTO Rooms VALUES (11, 2, 60, '310W', 'Infusion Suite 1');
INSERT INTO Rooms VALUES (12, 2, 60, '312W', 'Oncology Consultation');

-- 4. STAFF (16 Employees: 9 Doctors, 7 Nurses)
INSERT INTO Staff VALUES (1001, 1, 'Marcus', 'Vance', '616-555-1001', 'm.vance@grandriver.org', DATE '2018-03-15');
INSERT INTO Staff VALUES (1002, 1, 'Elena', 'Rostova', '616-555-1002', 'e.rostova@grandriver.org', DATE '2019-07-01');
INSERT INTO Staff VALUES (1003, 1, 'David', 'Kowalski', '616-555-1003', 'd.kowalski@grandriver.org', DATE '2020-01-10');
INSERT INTO Staff VALUES (1004, 1, 'Priya', 'Patel', '616-555-1004', 'p.patel@grandriver.org', DATE '2017-11-20');
INSERT INTO Staff VALUES (1005, 1, 'Samuel', 'Okafor', '616-555-1005', 's.okafor@grandriver.org', DATE '2021-05-12');
INSERT INTO Staff VALUES (1006, 1, 'Hannah', 'Lindqvist', '616-555-1006', 'h.lindqvist@grandriver.org', DATE '2016-09-04');
INSERT INTO Staff VALUES (2001, 2, 'Jonathan', 'Mercer', '616-555-2001', 'j.mercer@lakeshore.org', DATE '2019-02-18');
INSERT INTO Staff VALUES (2002, 2, 'Mei-Ling', 'Chen', '616-555-2002', 'm.chen@lakeshore.org', DATE '2020-08-24');
INSERT INTO Staff VALUES (2003, 2, 'Carlos', 'Mendoza', '616-555-2003', 'c.mendoza@lakeshore.org', DATE '2022-04-11');
-- Nurses
INSERT INTO Staff VALUES (1007, 1, 'Sarah', 'Jenkins', '616-555-1007', 's.jenkins@grandriver.org', DATE '2019-06-15');
INSERT INTO Staff VALUES (1008, 1, 'Tyler', 'Brooks', '616-555-1008', 't.brooks@grandriver.org', DATE '2021-02-01');
INSERT INTO Staff VALUES (1009, 1, 'Amina', 'Hassan', '616-555-1009', 'a.hassan@grandriver.org', DATE '2020-10-12');
INSERT INTO Staff VALUES (1010, 1, 'Rachel', 'Zimmerman', '616-555-1010', 'r.zimmerman@grandriver.org', DATE '2022-01-19');
INSERT INTO Staff VALUES (1011, 1, 'Kevin', 'Nguyen', '616-555-1011', 'k.nguyen@grandriver.org', DATE '2023-03-08');
INSERT INTO Staff VALUES (2004, 2, 'Laura', 'Bennett', '616-555-2004', 'l.bennett@lakeshore.org', DATE '2018-11-30');
INSERT INTO Staff VALUES (2005, 2, 'Grace', 'Gallagher', '616-555-2005', 'g.gallagher@lakeshore.org', DATE '2021-09-14');

-- 5. DOCTORS (9 Doctors - Cardiology has the highest count with 3 doctors)
INSERT INTO Doctors VALUES (101, 1001, 10, 'Interventional Cardiology', 'MI-MD-88412');
INSERT INTO Doctors VALUES (102, 1002, 10, 'Electrophysiology', 'MI-MD-89104');
INSERT INTO Doctors VALUES (103, 1003, 10, 'Preventive Cardiology', 'MI-MD-90211');
INSERT INTO Doctors VALUES (104, 1004, 20, 'Clinical Neurophysiology', 'MI-MD-85390');
INSERT INTO Doctors VALUES (105, 1005, 30, 'Emergency & Trauma Medicine', 'MI-MD-91455');
INSERT INTO Doctors VALUES (106, 1006, 40, 'Pediatric Pulmonology', 'MI-MD-82109');
INSERT INTO Doctors VALUES (201, 2001, 50, 'Orthopedic Surgery', 'MI-MD-87654');
INSERT INTO Doctors VALUES (202, 2002, 60, 'Medical Oncology', 'MI-MD-90877');
INSERT INTO Doctors VALUES (203, 2003, 60, 'Hematology Oncology', 'MI-MD-93412');

-- 6. NURSES (7 Nurses)
INSERT INTO Nurses VALUES (301, 1007, 10, 'CCRN - Critical Care Registered Nurse');
INSERT INTO Nurses VALUES (302, 1008, 10, 'CMC - Cardiac Medicine Certification');
INSERT INTO Nurses VALUES (303, 1009, 20, 'CNRN - Certified Neuroscience RN');
INSERT INTO Nurses VALUES (304, 1010, 30, 'CEN - Certified Emergency Nurse');
INSERT INTO Nurses VALUES (305, 1011, 40, 'CPN - Certified Pediatric Nurse');
INSERT INTO Nurses VALUES (401, 2004, 50, 'ONC - Orthopaedic Nurse Certified');
INSERT INTO Nurses VALUES (402, 2005, 60, 'OCN - Oncology Certified Nurse');

-- 7. PATIENTS (15 Patients)
INSERT INTO Patients VALUES (501, 'Arthur', 'Pendelton', DATE '1962-04-12', 'Male', '616-555-3001', 'arthur.p@email.com', '142 Oak St, Grand Rapids, MI');
INSERT INTO Patients VALUES (502, 'Beatrice', 'Holloway', DATE '1975-09-23', 'Female', '616-555-3002', 'b.holloway@email.com', '88 Maple Ave, Wyoming, MI');
INSERT INTO Patients VALUES (503, 'Caleb', 'Thornton', DATE '1988-12-05', 'Male', '616-555-3003', 'cthornton@email.com', '319 Pine Rd, Kentwood, MI');
INSERT INTO Patients VALUES (504, 'Diana', 'Morales', DATE '1994-03-17', 'Female', '616-555-3004', 'diana.m@email.com', '740 Wealthy St, Grand Rapids, MI');
INSERT INTO Patients VALUES (505, 'Ethan', 'Vanderbilt', DATE '2014-07-30', 'Male', '616-555-3005', 'vanderbilt.fam@email.com', '221 Lake Dr, East Grand Rapids, MI');
INSERT INTO Patients VALUES (506, 'Fiona', 'McAllister', DATE '1954-11-11', 'Female', '616-555-3006', 'fiona.mc@email.com', '509 Fulton St, Grand Rapids, MI');
INSERT INTO Patients VALUES (507, 'George', 'Khoury', DATE '1981-02-28', 'Male', '616-555-3007', 'gkhoury@email.com', '912 Alpine Ave, Grand Rapids, MI');
INSERT INTO Patients VALUES (508, 'Hannah', 'Sorensen', DATE '1969-06-14', 'Female', '616-555-3008', 'hsorensen@email.com', '15 River Ave, Holland, MI');
INSERT INTO Patients VALUES (509, 'Isaac', 'Bautista', DATE '1999-10-02', 'Male', '616-555-3009', 'ibautista@email.com', '404 Waverly Rd, Holland, MI');
INSERT INTO Patients VALUES (510, 'Jasmine', 'Alvarez', DATE '1985-08-19', 'Female', '616-555-3010', 'jalvarez@email.com', '67 Ottawa Beach Rd, Holland, MI');
INSERT INTO Patients VALUES (511, 'Kenneth', 'Osei', DATE '1971-01-09', 'Male', '616-555-3011', 'k.osei@email.com', '830 Burton St, Grand Rapids, MI');
INSERT INTO Patients VALUES (512, 'Lydia', 'Kowalska', DATE '2017-05-22', 'Female', '616-555-3012', 'm.kowalska@email.com', '129 Forest Hill Ave, Grand Rapids, MI');
INSERT INTO Patients VALUES (513, 'Malcolm', 'Garrison', DATE '1958-12-30', 'Male', '616-555-3013', 'mgarrison@email.com', '950 Butternut Dr, Holland, MI');
INSERT INTO Patients VALUES (514, 'Nadia', 'Petrova', DATE '1991-04-04', 'Female', '616-555-3014', 'npetrova@email.com', '310 Leonard St, Grand Rapids, MI');
INSERT INTO Patients VALUES (515, 'Owen', 'Fitzgerald', DATE '1979-08-27', 'Non-Binary', '616-555-3015', 'ofitz@email.com', '480 Division Ave, Grand Rapids, MI');

-- 8. INSURANCES (12 Policies - some patients are self-pay/uninsured)
INSERT INTO Insurances VALUES (601, 501, 'Blue Cross Blue Shield of MI', 'BCB-992810', 50000.00);
INSERT INTO Insurances VALUES (602, 502, 'Priority Health', 'PRI-441092', 75000.00);
INSERT INTO Insurances VALUES (603, 503, 'Aetna Health', 'AET-773120', 40000.00);
INSERT INTO Insurances VALUES (604, 504, 'UnitedHealthcare', 'UHC-119283', 60000.00);
INSERT INTO Insurances VALUES (605, 505, 'Blue Cross Blue Shield of MI', 'BCB-883712', 100000.00);
INSERT INTO Insurances VALUES (606, 506, 'Medicare Part B', 'MED-550192', 80000.00);
INSERT INTO Insurances VALUES (607, 508, 'Priority Health', 'PRI-662910', 50000.00);
INSERT INTO Insurances VALUES (608, 509, 'Cigna Health', 'CIG-330194', 35000.00);
INSERT INTO Insurances VALUES (609, 510, 'Blue Cross Blue Shield of MI', 'BCB-774821', 90000.00);
INSERT INTO Insurances VALUES (610, 511, 'Aetna Health', 'AET-882019', 45000.00);
INSERT INTO Insurances VALUES (611, 512, 'Priority Health', 'PRI-991044', 100000.00);
INSERT INTO Insurances VALUES (612, 513, 'Medicare Part B', 'MED-774123', 85000.00);

-- 9. APPOINTMENTS (22 Appointments across Completed, Scheduled, Missed, Canceled)
INSERT INTO Appointments VALUES (701, 501, 101, 1, 1, 10, DATE '2026-10-01', '09:00 AM', 'Completed');
INSERT INTO Appointments VALUES (702, 502, 102, 2, 1, 10, DATE '2026-10-01', '10:30 AM', 'Completed');
INSERT INTO Appointments VALUES (703, 503, 104, 3, 1, 20, DATE '2026-10-02', '01:00 PM', 'Completed');
INSERT INTO Appointments VALUES (704, 504, 105, 5, 1, 30, DATE '2026-10-03', '03:15 PM', 'Completed');
INSERT INTO Appointments VALUES (705, 505, 106, 7, 1, 40, DATE '2026-10-04', '11:00 AM', 'Completed');
INSERT INTO Appointments VALUES (706, 506, 101, 1, 1, 10, DATE '2026-10-05', '09:30 AM', 'Completed');
INSERT INTO Appointments VALUES (707, 507, 103, 1, 1, 10, DATE '2026-10-06', '02:00 PM', 'Missed');
INSERT INTO Appointments VALUES (708, 508, 201, 9, 2, 50, DATE '2026-10-07', '10:00 AM', 'Completed');
INSERT INTO Appointments VALUES (709, 509, 201, 10, 2, 50, DATE '2026-10-08', '01:30 PM', 'Canceled');
INSERT INTO Appointments VALUES (710, 510, 202, 12, 2, 60, DATE '2026-10-09', '09:00 AM', 'Completed');
INSERT INTO Appointments VALUES (711, 511, 104, 4, 1, 20, DATE '2026-10-10', '02:30 PM', 'Completed');
INSERT INTO Appointments VALUES (712, 512, 106, 8, 1, 40, DATE '2026-10-11', '10:15 AM', 'Completed');
INSERT INTO Appointments VALUES (713, 513, 203, 11, 2, 60, DATE '2026-10-12', '08:30 AM', 'Completed');
INSERT INTO Appointments VALUES (714, 514, 105, 6, 1, 30, DATE '2026-10-13', '04:00 PM', 'Completed');
INSERT INTO Appointments VALUES (715, 515, 102, 2, 1, 10, DATE '2026-10-14', '11:30 AM', 'Missed');
INSERT INTO Appointments VALUES (716, 501, 101, 1, 1, 10, DATE '2026-10-15', '09:00 AM', 'Scheduled');
INSERT INTO Appointments VALUES (717, 503, 104, 3, 1, 20, DATE '2026-10-15', '10:00 AM', 'Scheduled');
INSERT INTO Appointments VALUES (718, 508, 201, 9, 2, 50, DATE '2026-10-15', '11:00 AM', 'Scheduled');
INSERT INTO Appointments VALUES (719, 510, 202, 12, 2, 60, DATE '2026-10-15', '01:30 PM', 'Scheduled');
INSERT INTO Appointments VALUES (720, 502, 101, 2, 1, 10, DATE '2026-10-18', '02:00 PM', 'Scheduled');
INSERT INTO Appointments VALUES (721, 506, 103, 1, 1, 10, DATE '2026-10-20', '09:15 AM', 'Canceled');
INSERT INTO Appointments VALUES (722, 511, 101, 1, 1, 10, DATE '2026-10-22', '10:45 AM', 'Scheduled');

-- 10. MEDICAL RECORDS (14 Records)
INSERT INTO MedicalRecords VALUES (801, 501, 101, 701, DATE '2026-10-01', 'Essential Hypertension & Mild Angina', 'Prescribed Lisinopril; low-sodium diet');
INSERT INTO MedicalRecords VALUES (802, 502, 102, 702, DATE '2026-10-01', 'Paroxysmal Atrial Fibrillation', 'Started Apixaban; ordered Holter monitor');
INSERT INTO MedicalRecords VALUES (803, 503, 104, 703, DATE '2026-10-02', 'Chronic Migraine without Aura', 'Prescribed Sumatriptan; ordered brain MRI');
INSERT INTO MedicalRecords VALUES (804, 504, 105, 704, DATE '2026-10-03', 'Acute Grade II Ankle Sprain', 'RICE protocol, air cast, Ibuprofen');
INSERT INTO MedicalRecords VALUES (805, 505, 106, 705, DATE '2026-10-04', 'Moderate Persistent Pediatric Asthma', 'Albuterol rescue inhaler and daily Fluticasone');
INSERT INTO MedicalRecords VALUES (806, 506, 101, 706, DATE '2026-10-05', 'Hyperlipidemia & Coronary Artery Disease', 'Initiated Atorvastatin 40mg; lipid panel ordered');
INSERT INTO MedicalRecords VALUES (807, 508, 201, 708, DATE '2026-10-07', 'Right Knee Osteoarthritis', 'Physical therapy referral and Meloxicam');
INSERT INTO MedicalRecords VALUES (808, 510, 202, 710, DATE '2026-10-09', 'Stage II Breast Carcinoma - Follow-up', 'Routine oncology labs and Tamoxifen refill');
INSERT INTO MedicalRecords VALUES (809, 511, 104, 711, DATE '2026-10-10', 'Peripheral Neuropathy', 'Gabapentin therapy; ordered nerve conduction study');
INSERT INTO MedicalRecords VALUES (810, 512, 106, 712, DATE '2026-10-11', 'Acute Streptococcal Pharyngitis', '10-day course of Amoxicillin');
INSERT INTO MedicalRecords VALUES (811, 513, 203, 713, DATE '2026-10-12', 'Iron Deficiency Anemia', 'Oral ferrous sulfate; CBC follow-up in 4 weeks');
INSERT INTO MedicalRecords VALUES (812, 514, 105, 714, DATE '2026-10-13', 'Acute Laceration of Left Forearm', '7 sutures placed; tetanus booster administered');
INSERT INTO MedicalRecords VALUES (813, 501, 101, NULL, DATE '2026-06-15', 'Annual Cardiac Checkup', 'Routine ECG normal; continued current meds');
INSERT INTO MedicalRecords VALUES (814, 506, 102, NULL, DATE '2026-07-20', 'Palpitations Evaluation', 'Recommended stress echocardiogram');

-- 11. TESTS (15 Tests - mix of Completed, Pending, In Progress)
INSERT INTO Tests VALUES (901, 501, 101, '12-Lead Electrocardiogram (ECG)', DATE '2026-10-01', 'Normal sinus rhythm, rate 72 bpm', 'Completed');
INSERT INTO Tests VALUES (902, 501, 101, 'Basic Metabolic Panel (BMP)', DATE '2026-10-01', 'Potassium 4.2 mmol/L, Creatinine 1.0 mg/dL', 'Completed');
INSERT INTO Tests VALUES (903, 502, 102, '48-Hour Holter Monitor', DATE '2026-10-02', NULL, 'Pending');
INSERT INTO Tests VALUES (904, 503, 104, 'Brain MRI without Contrast', DATE '2026-10-04', NULL, 'Pending');
INSERT INTO Tests VALUES (905, 504, 105, 'Right Ankle X-Ray (3 Views)', DATE '2026-10-03', 'No acute fracture; soft tissue swelling', 'Completed');
INSERT INTO Tests VALUES (906, 505, 106, 'Spirometry Pulmonary Function Test', DATE '2026-10-04', 'FEV1 82% predicted, reversible with bronchodilator', 'Completed');
INSERT INTO Tests VALUES (907, 506, 101, 'Fasting Lipid Panel', DATE '2026-10-05', 'LDL 158 mg/dL (High), HDL 44 mg/dL', 'Completed');
INSERT INTO Tests VALUES (908, 506, 101, 'Stress Echocardiogram', DATE '2026-10-08', NULL, 'In Progress');
INSERT INTO Tests VALUES (909, 508, 201, 'Right Knee MRI', DATE '2026-10-09', 'Moderate medial compartment cartilage loss', 'Completed');
INSERT INTO Tests VALUES (910, 510, 202, 'Comprehensive Metabolic Panel & CA 15-3', DATE '2026-10-09', 'CA 15-3 within normal limits (18 U/mL)', 'Completed');
INSERT INTO Tests VALUES (911, 511, 104, 'Electromyography (EMG)', DATE '2026-10-12', NULL, 'Pending');
INSERT INTO Tests VALUES (912, 512, 106, 'Rapid Strep Antigen Test', DATE '2026-10-11', 'Positive for Group A Streptococcus', 'Completed');
INSERT INTO Tests VALUES (913, 513, 203, 'Complete Blood Count (CBC) & Ferritin', DATE '2026-10-12', 'Hemoglobin 10.4 g/dL (Low), Ferritin 11 ng/mL', 'Completed');
INSERT INTO Tests VALUES (914, 513, 203, 'Reticulocyte Count', DATE '2026-10-13', NULL, 'In Progress');
INSERT INTO Tests VALUES (915, 502, 102, 'Thyroid Stimulating Hormone (TSH)', DATE '2026-10-01', 'TSH 2.1 mIU/L (Normal)', 'Completed');

-- 12. MEDICATIONS (10 Medications)
INSERT INTO Medications VALUES (1101, 'Lisinopril', 'Lupin Pharmaceuticals', 'ACE inhibitor used to treat high blood pressure and heart failure');
INSERT INTO Medications VALUES (1102, 'Apixaban', 'Bristol-Myers Squibb', 'Direct factor Xa inhibitor anticoagulant for stroke prevention in AFib');
INSERT INTO Medications VALUES (1103, 'Sumatriptan', 'GlaxoSmithKline', 'Triptan serotonin receptor agonist for acute migraine headaches');
INSERT INTO Medications VALUES (1104, 'Ibuprofen', 'Perrigo Company', 'NSAID used for pain relief and inflammation reduction');
INSERT INTO Medications VALUES (1105, 'Albuterol Sulfate', 'Teva Pharmaceuticals', 'Short-acting beta-agonist bronchodilator rescue inhaler');
INSERT INTO Medications VALUES (1106, 'Atorvastatin', 'Pfizer Inc.', 'HMG-CoA reductase inhibitor (statin) to lower LDL cholesterol');
INSERT INTO Medications VALUES (1107, 'Meloxicam', 'Boehringer Ingelheim', 'Prescription NSAID for osteoarthritis pain and stiffness');
INSERT INTO Medications VALUES (1108, 'Tamoxifen', 'AstraZeneca', 'Selective estrogen receptor modulator for hormone-receptor-positive breast cancer');
INSERT INTO Medications VALUES (1109, 'Gabapentin', 'Pfizer Inc.', 'Anticonvulsant used to treat neuropathic nerve pain');
INSERT INTO Medications VALUES (1110, 'Amoxicillin', 'Sandoz Inc.', 'Penicillin-class broad-spectrum antibiotic for bacterial infections');

-- 13. PRESCRIPTIONS (14 Prescriptions)
INSERT INTO Prescriptions VALUES (1201, 501, 101, 801, 1101, '10 mg', 'Once daily in the morning', DATE '2026-10-01', DATE '2027-04-01');
INSERT INTO Prescriptions VALUES (1202, 502, 102, 802, 1102, '5 mg', 'Twice daily with or without food', DATE '2026-10-01', DATE '2027-04-01');
INSERT INTO Prescriptions VALUES (1203, 503, 104, 803, 1103, '50 mg', 'At onset of migraine; max 200mg/24hr', DATE '2026-10-02', DATE '2027-01-02');
INSERT INTO Prescriptions VALUES (1204, 504, 105, 804, 1104, '600 mg', 'Every 6 hours as needed for pain', DATE '2026-10-03', DATE '2026-10-17');
INSERT INTO Prescriptions VALUES (1205, 505, 106, 805, 1105, '90 mcg/actuation', '2 puffs every 4-6 hours as needed', DATE '2026-10-04', DATE '2027-10-04');
INSERT INTO Prescriptions VALUES (1206, 506, 101, 806, 1106, '40 mg', 'Once daily at bedtime', DATE '2026-10-05', DATE '2027-04-05');
INSERT INTO Prescriptions VALUES (1207, 508, 201, 807, 1107, '15 mg', 'Once daily with food', DATE '2026-10-07', DATE '2027-01-07');
INSERT INTO Prescriptions VALUES (1208, 510, 202, 808, 1108, '20 mg', 'Once daily', DATE '2026-10-09', DATE '2027-10-09');
INSERT INTO Prescriptions VALUES (1209, 511, 104, 809, 1109, '300 mg', 'Three times daily', DATE '2026-10-10', DATE '2027-04-10');
INSERT INTO Prescriptions VALUES (1210, 512, 106, 810, 1110, '500 mg', 'Twice daily for 10 days', DATE '2026-10-11', DATE '2026-10-21');
INSERT INTO Prescriptions VALUES (1211, 501, 101, 801, 1106, '20 mg', 'Once daily at bedtime', DATE '2026-10-01', DATE '2027-04-01');
INSERT INTO Prescriptions VALUES (1212, 506, 101, 806, 1101, '5 mg', 'Once daily', DATE '2026-10-05', DATE '2027-04-05');
INSERT INTO Prescriptions VALUES (1213, 508, 201, 807, 1104, '400 mg', 'Every 8 hours as needed for breakthrough pain', DATE '2026-10-07', DATE '2026-11-07');
INSERT INTO Prescriptions VALUES (1214, 514, 105, 812, 1104, '600 mg', 'Every 6 hours for 5 days', DATE '2026-10-13', DATE '2026-10-18');

-- 14. BILLINGS (16 Invoices - Paid, Unpaid, Partial, Pending Insurance)
INSERT INTO Billings VALUES (1301, 501, 701, 601, DATE '2026-10-02', 450.00, 'Paid');
INSERT INTO Billings VALUES (1302, 502, 702, 602, DATE '2026-10-02', 1250.00, 'Pending Insurance');
INSERT INTO Billings VALUES (1303, 503, 703, 603, DATE '2026-10-03', 1800.00, 'Partial');
INSERT INTO Billings VALUES (1304, 504, 704, 604, DATE '2026-10-04', 920.00, 'Paid');
INSERT INTO Billings VALUES (1305, 505, 705, 605, DATE '2026-10-05', 340.00, 'Paid');
INSERT INTO Billings VALUES (1306, 506, 706, 606, DATE '2026-10-06', 2100.00, 'Unpaid');
INSERT INTO Billings VALUES (1307, 507, 707, NULL, DATE '2026-10-06', 150.00, 'Unpaid'); 
INSERT INTO Billings VALUES (1308, 508, 708, 607, DATE '2026-10-08', 1450.00, 'Paid');
INSERT INTO Billings VALUES (1309, 510, 710, 609, DATE '2026-10-10', 3200.00, 'Partial');
INSERT INTO Billings VALUES (1310, 511, 711, 610, DATE '2026-10-11', 1100.00, 'Unpaid');
INSERT INTO Billings VALUES (1311, 512, 712, 611, DATE '2026-10-12', 275.00, 'Paid');
INSERT INTO Billings VALUES (1312, 513, 713, 612, DATE '2026-10-13', 890.00, 'Pending Insurance');
INSERT INTO Billings VALUES (1313, 514, 714, NULL, DATE '2026-10-14', 680.00, 'Unpaid'); 
INSERT INTO Billings VALUES (1314, 515, 715, NULL, DATE '2026-10-14', 150.00, 'Unpaid'); 
INSERT INTO Billings VALUES (1315, 501, 716, 601, DATE '2026-10-15', 300.00, 'Unpaid');
INSERT INTO Billings VALUES (1316, 506, 706, 606, DATE '2026-10-16', 650.00, 'Unpaid'); 

COMMIT;

-- ----------------------------------------------------------------------------
-- SECTION 3: INDEXING & EXPLAIN PLAN VERIFICATION
-- ----------------------------------------------------------------------------

-- 1. Composite index on Appointments(DoctorID, AppointmentDate)
-- Justification: High selectivity on DoctorID + Date; speeds up doctor schedule lookups (Q7, Q8, Q10).
CREATE INDEX idx_appt_doc_date ON Appointments(DoctorID, AppointmentDate);

-- 2. Foreign Key index on Billings(PatientID)
-- Justification: Eliminates full table scans when joining Patients to Billings and aggregating balances (Q19).
CREATE INDEX idx_billings_patient ON Billings(PatientID);

-- 3. Composite index on Tests(PatientID, TestStatus)
-- Justification: Speeds up patient lab lookups and filtering for 'Pending'/'In Progress' tests (Q13, Q15).
CREATE INDEX idx_tests_patient_status ON Tests(PatientID, TestStatus);

-- 4. Foreign Key index on Prescriptions(MedicationID)
-- Justification: Speeds up reverse lookups identifying all medical records containing a specific drug (Q17).
CREATE INDEX idx_prescriptions_med ON Prescriptions(MedicationID);

-- Verify Index Usage via EXPLAIN PLAN
EXPLAIN PLAN FOR
SELECT AppointmentID, PatientID, AppointmentTime, RoomID, Status
FROM Appointments
WHERE DoctorID = 101 AND AppointmentDate = DATE '2026-10-15';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- ----------------------------------------------------------------------------
-- SECTION 4: SQL QUERIES ANSWERING ALL 20 MILESTONE 1 DOMAIN QUESTIONS
-- ----------------------------------------------------------------------------

-- Q1: How many doctors work in each department?
SELECT d.DepartmentID, d.DepartmentName, h.HospitalName, COUNT(doc.DoctorID) AS DoctorCount
FROM Departments d
JOIN Hospitals h ON d.HospitalID = h.HospitalID
LEFT JOIN Doctors doc ON d.DepartmentID = doc.DepartmentID
GROUP BY d.DepartmentID, d.DepartmentName, h.HospitalName
ORDER BY DoctorCount DESC;

-- Q2: What are the names, specialties, and contact information of all doctors in a specific department (e.g., Cardiology)?
SELECT s.FirstName || ' ' || s.LastName AS DoctorName,
       doc.Specialty, doc.LicenseNumber, s.PhoneNumber, s.Email
FROM Doctors doc
JOIN Staff s ON doc.StaffID = s.StaffID
JOIN Departments d ON doc.DepartmentID = d.DepartmentID
WHERE d.DepartmentName = 'Cardiology';

-- Q3: Which department has the highest number of doctors? (Subquery + Aggregate)
SELECT d.DepartmentName, h.HospitalName, COUNT(doc.DoctorID) AS DoctorCount
FROM Departments d
JOIN Hospitals h ON d.HospitalID = h.HospitalID
JOIN Doctors doc ON d.DepartmentID = doc.DepartmentID
GROUP BY d.DepartmentID, d.DepartmentName, h.HospitalName
HAVING COUNT(doc.DoctorID) = (
    SELECT MAX(COUNT(DoctorID))
    FROM Doctors
    GROUP BY DepartmentID
);

-- Q4: How many nurses are assigned to each department?
SELECT d.DepartmentName, h.HospitalName, COUNT(n.NurseID) AS NurseCount
FROM Departments d
JOIN Hospitals h ON d.HospitalID = h.HospitalID
LEFT JOIN Nurses n ON d.DepartmentID = n.DepartmentID
GROUP BY d.DepartmentName, h.HospitalName
ORDER BY NurseCount DESC;

-- Q5: How many patients are registered in the hospital?
SELECT COUNT(*) AS TotalRegisteredPatients FROM Patients;

-- Q6: What appointments does a specific patient have scheduled (e.g., PatientID = 501)?
SELECT a.AppointmentID, a.AppointmentDate, a.AppointmentTime, a.Status,
       s.FirstName || ' ' || s.LastName AS DoctorName,
       d.DepartmentName, r.RoomNumber
FROM Appointments a
JOIN Doctors doc ON a.DoctorID = doc.DoctorID
JOIN Staff s ON doc.StaffID = s.StaffID
JOIN Departments d ON a.DepartmentID = d.DepartmentID
JOIN Rooms r ON a.RoomID = r.RoomID AND a.HospitalID = r.HospitalID AND a.DepartmentID = r.DepartmentID
WHERE a.PatientID = 501
ORDER BY a.AppointmentDate;

-- Q7: Which doctors have appointments scheduled on a particular date (e.g., 2026-10-15)?
SELECT DISTINCT doc.DoctorID, s.FirstName || ' ' || s.LastName AS DoctorName,
       doc.Specialty, d.DepartmentName
FROM Appointments a
JOIN Doctors doc ON a.DoctorID = doc.DoctorID
JOIN Staff s ON doc.StaffID = s.StaffID
JOIN Departments d ON doc.DepartmentID = d.DepartmentID
WHERE a.AppointmentDate = DATE '2026-10-15';

-- Q8: How many appointments does each doctor have within a given time period (Oct 1 - Oct 31, 2026)?
SELECT doc.DoctorID, s.FirstName || ' ' || s.LastName AS DoctorName,
       COUNT(a.AppointmentID) AS TotalAppointments
FROM Doctors doc
JOIN Staff s ON doc.StaffID = s.StaffID
LEFT JOIN Appointments a ON doc.DoctorID = a.DoctorID
    AND a.AppointmentDate BETWEEN DATE '2026-10-01' AND DATE '2026-10-31'
GROUP BY doc.DoctorID, s.FirstName, s.LastName
ORDER BY TotalAppointments DESC;

-- Q9: Which patients have missed or canceled appointments? (Subquery)
SELECT PatientID, FirstName, LastName, PhoneNumber, Email
FROM Patients
WHERE PatientID IN (
    SELECT DISTINCT PatientID
    FROM Appointments
    WHERE Status IN ('Missed', 'Canceled')
);

-- Q10: Which rooms are assigned to appointments on a particular date (e.g., 2026-10-15)?
SELECT a.AppointmentTime, r.RoomNumber, r.RoomType, d.DepartmentName, h.HospitalName,
       s.FirstName || ' ' || s.LastName AS DoctorName,
       p.FirstName || ' ' || p.LastName AS PatientName
FROM Appointments a
JOIN Rooms r ON a.RoomID = r.RoomID AND a.HospitalID = r.HospitalID AND a.DepartmentID = r.DepartmentID
JOIN Departments d ON r.DepartmentID = d.DepartmentID
JOIN Hospitals h ON r.HospitalID = h.HospitalID
JOIN Doctors doc ON a.DoctorID = doc.DoctorID
JOIN Staff s ON doc.StaffID = s.StaffID
JOIN Patients p ON a.PatientID = p.PatientID
WHERE a.AppointmentDate = DATE '2026-10-15'
ORDER BY a.AppointmentTime;

-- Q11: What diagnoses and treatments are recorded for a specific patient (e.g., PatientID = 501)?
SELECT mr.RecordID, mr.RecordDate, mr.Diagnosis, mr.Treatment,
       s.FirstName || ' ' || s.LastName AS RecordedByDoctor
FROM MedicalRecords mr
JOIN Doctors doc ON mr.DoctorID = doc.DoctorID
JOIN Staff s ON doc.StaffID = s.StaffID
WHERE mr.PatientID = 501
ORDER BY mr.RecordDate DESC;

-- Q12: Which doctor created a particular patient's medical record (e.g., RecordID = 803)?
SELECT mr.RecordID, p.FirstName || ' ' || p.LastName AS PatientName,
       s.FirstName || ' ' || s.LastName AS DoctorName,
       doc.Specialty, doc.LicenseNumber, mr.RecordDate, mr.Diagnosis
FROM MedicalRecords mr
JOIN Patients p ON mr.PatientID = p.PatientID
JOIN Doctors doc ON mr.DoctorID = doc.DoctorID
JOIN Staff s ON doc.StaffID = s.StaffID
WHERE mr.RecordID = 803;

-- Q13: What medical tests has a specific patient received, and what were the results (e.g., PatientID = 501)?
SELECT TestID, TestName, TestDate, TestStatus, NVL(Result, 'Awaiting Results') AS Result
FROM Tests
WHERE PatientID = 501
ORDER BY TestDate;

-- Q14: How many tests has each doctor ordered?
SELECT doc.DoctorID, s.FirstName || ' ' || s.LastName AS DoctorName,
       COUNT(t.TestID) AS TestsOrdered
FROM Doctors doc
JOIN Staff s ON doc.StaffID = s.StaffID
LEFT JOIN Tests t ON doc.DoctorID = t.DoctorID
GROUP BY doc.DoctorID, s.FirstName, s.LastName
ORDER BY TestsOrdered DESC;

-- Q15: Which patients have outstanding or pending test results?
SELECT p.PatientID, p.FirstName || ' ' || p.LastName AS PatientName,
       p.PhoneNumber, t.TestName, t.TestDate, t.TestStatus
FROM Tests t
JOIN Patients p ON t.PatientID = p.PatientID
WHERE t.TestStatus IN ('Pending', 'In Progress')
ORDER BY t.TestDate;

-- Q16: What medications have been prescribed to a specific patient (e.g., PatientID = 501)?
SELECT m.MedicationName, pr.Dosage, pr.Frequency, pr.StartDate, pr.EndDate,
       s.FirstName || ' ' || s.LastName AS PrescribingDoctor
FROM Prescriptions pr
JOIN Medications m ON pr.MedicationID = m.MedicationID
JOIN Doctors doc ON pr.DoctorID = doc.DoctorID
JOIN Staff s ON doc.StaffID = s.StaffID
WHERE pr.PatientID = 501;

-- Q17: Which medical records include a particular medication (e.g., 'Ibuprofen')?
SELECT mr.RecordID, mr.RecordDate, p.FirstName || ' ' || p.LastName AS PatientName,
       mr.Diagnosis, m.MedicationName, pr.Dosage, pr.Frequency
FROM Prescriptions pr
JOIN MedicalRecords mr ON pr.RecordID = mr.RecordID
JOIN Medications m ON pr.MedicationID = m.MedicationID
JOIN Patients p ON mr.PatientID = p.PatientID
WHERE m.MedicationName = 'Ibuprofen';

-- Q18: What dosage and frequency were prescribed for each medication across all prescriptions?
SELECT m.MedicationName, pr.Dosage, pr.Frequency, COUNT(pr.PrescriptionID) AS TimesPrescribed
FROM Medications m
JOIN Prescriptions pr ON m.MedicationID = pr.MedicationID
GROUP BY m.MedicationName, pr.Dosage, pr.Frequency
ORDER BY m.MedicationName;

-- Q19: What is the total amount billed to each patient, and how much of that amount remains unpaid?
SELECT p.PatientID, p.FirstName || ' ' || p.LastName AS PatientName,
       SUM(b.Amount) AS TotalBilled,
       SUM(CASE WHEN b.PaymentStatus IN ('Unpaid', 'Partial', 'Pending Insurance') THEN b.Amount ELSE 0 END) AS AmountRemainingUnpaid
FROM Patients p
JOIN Billings b ON p.PatientID = b.PatientID
GROUP BY p.PatientID, p.FirstName, p.LastName
ORDER BY AmountRemainingUnpaid DESC;

-- Q20: Which hospital departments have the highest total billing amounts?
SELECT d.DepartmentName, h.HospitalName, SUM(b.Amount) AS TotalDepartmentBilling
FROM Billings b
JOIN Appointments a ON b.AppointmentID = a.AppointmentID
JOIN Departments d ON a.DepartmentID = d.DepartmentID
JOIN Hospitals h ON d.HospitalID = h.HospitalID
GROUP BY d.DepartmentName, h.HospitalName
ORDER BY TotalDepartmentBilling DESC;

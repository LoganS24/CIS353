--TABLE CREATION SCRIPT

CREATE TABLE Staff (
    StaffID NUMBER PRIMARY KEY, 
    HospitalID NUMBER, 
    FirstName VARCHAR2(50), 
    LastName VARCHAR2(50),
    PhoneNumber VARCHAR2(15) UNIQUE,
    Email VARCHAR2(100) UNIQUE,
    HireDate DATE
);

CREATE TABLE Doctors (
    DoctorID NUMBER PRIMARY KEY, 
    StaffID NUMBER REFERENCES Staff(StaffID),
    DepartmentID NUMBER, 
    Specialty VARCHAR2(100),
    LicenseNumber VARCHAR2(50) UNIQUE
);

CREATE TABLE Nurses (
    NurseID NUMBER PRIMARY KEY,
    StaffID NUMBER REFERENCES Staff(StaffID),
    DepartmentID NUMBER REFERENCES Departments(DepartmentID),
    Certification VARCHAR2(100)
);

CREATE TABLE Departments (
    DepartmentID NUMBER PRIMARY KEY,
    HospitalID NUMBER REFERENCES Hospitals(HospitalID),
    DepartmentName VARCHAR2(100) UNIQUE,
    Location VARCHAR2(100)
);

CREATE TABLE Hospitals (
    HospitalID NUMBER PRIMARY KEY,
    HospitalName VARCHAR2(100) UNIQUE,
    Address VARCHAR2(200),
    PhoneNumber VARCHAR2(15) UNIQUE
);

CREATE TABLE Rooms (
    RoomID NUMBER PRIMARY KEY,
    HospitalID NUMBER REFERENCES Hospitals(HospitalID),
    DepartmentID NUMBER REFERENCES Departments(DepartmentID),
    RoomNumber VARCHAR2(10),
    RoomType VARCHAR2(50)
);

CREATE TABLE Appointments (
    AppointmentID NUMBER PRIMARY KEY,
    PatientID NUMBER REFERENCES Patients(PatientID),
    DoctorID NUMBER REFERENCES Doctors(DoctorID),
    AppointmentDate DATE,
    AppointmentTime VARCHAR2(10),
    Status VARCHAR2(200)
);

CREATE TABLE Tests (
    TestID NUMBER PRIMARY KEY,
    PatientID NUMBER REFERENCES Patients(PatientID),
    DoctorID NUMBER REFERENCES Doctors(DoctorID),
    TestName VARCHAR2(100),
    TestDate DATE,
    Result VARCHAR2(200),
    TestStatus VARCHAR2(50)
);

CREATE TABLE Patients (
    PatientID NUMBER PRIMARY KEY,
    FirstName VARCHAR2(50),
    LastName VARCHAR2(50),
    DateOfBirth DATE,
    Gender VARCHAR2(10),
    PhoneNumber VARCHAR2(15) UNIQUE,
    Email VARCHAR2(100) UNIQUE,
    Address VARCHAR2(200)
);

CREATE TABLE Prescriptions (
    PrescriptionID NUMBER PRIMARY KEY,
    PatientID NUMBER REFERENCES Patients(PatientID),
    DoctorID NUMBER REFERENCES Doctors(DoctorID),
    RecordID NUMBER REFERENCES MedicalRecords(RecordID),
    MedicationID NUMBER REFERENCES Medications(MedicationID),
    Dosage VARCHAR2(50),
    Frequency VARCHAR2(50),
    StartDate DATE,
    EndDate DATE
);

CREATE TABLE Medications (
    MedicationID NUMBER PRIMARY KEY,
    MedicationName VARCHAR2(100) UNIQUE,
    Manufacturer VARCHAR2(100),
    Description VARCHAR2(200)
);

CREATE TABLE MedicalRecords (
    RecordID NUMBER PRIMARY KEY,
    PatientID NUMBER REFERENCES Patients(PatientID),
    DoctorID NUMBER REFERENCES Doctors(DoctorID),
    AppointmentID NUMBER NULL REFERENCES Appointments(AppointmentID),
    RecordDate DATE,
    Diagnosis VARCHAR2(200),
    Treatment VARCHAR2(200)
);

CREATE TABLE Billings (
    BillingID NUMBER PRIMARY KEY,
    PatientID NUMBER REFERENCES Patients(PatientID),
    AppointmentID NUMBER NULL REFERENCES Appointments(AppointmentID),
    InsuranceID NUMBER NULL REFERENCES Insurances(InsuranceID),
    BillingDate DATE,
    Amount NUMBER(10, 2),
    PaymentStatus VARCHAR2(50)
);

CREATE TABLE Insurances (
    InsuranceID NUMBER PRIMARY KEY,
    PatientID NUMBER REFERENCES Patients(PatientID),
    ProviderName VARCHAR2(100),
    PolicyNumber VARCHAR2(50) UNIQUE,
    CoverageAmount NUMBER(10, 2)
);

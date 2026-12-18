
-- ============================================================
-- COURIER FLOW & PARCEL TRACKING SYSTEM
-- COMPLETE DATABASE RECREATION
-- MySQL Workbench
-- ============================================================

-- WARNING: This deletes the previous database with this name.
DROP DATABASE IF EXISTS courier_tracking_db;

CREATE DATABASE courier_tracking_db;

USE courier_tracking_db;


-- ============================================================
-- PHASE 3: CREATE 11 CORE TABLES
-- ============================================================

-- 1. CUSTOMER

CREATE TABLE Customer (
    Customer_ID VARCHAR(20) PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Email VARCHAR(100) NOT NULL UNIQUE,
    Address TEXT NOT NULL
);


-- 2. CUSTOMER PHONE

CREATE TABLE Customer_Phone (
    Customer_ID VARCHAR(20) NOT NULL,
    Phone_Number VARCHAR(10) NOT NULL,

    PRIMARY KEY (Customer_ID, Phone_Number),

    CONSTRAINT fk_phone_customer
    FOREIGN KEY (Customer_ID)
    REFERENCES Customer(Customer_ID)
    ON DELETE CASCADE,

    CONSTRAINT chk_phone_digits
    CHECK (Phone_Number REGEXP '^[0-9]{10}$')
);


-- 3. LOGISTICS FACILITY

CREATE TABLE Logistics_Facility (
    Facility_ID VARCHAR(20) PRIMARY KEY,
    Facility_Name VARCHAR(100) NOT NULL,
    Facility_Type VARCHAR(20) NOT NULL,
    Contact_No VARCHAR(15) NOT NULL,
    Address TEXT NOT NULL,

    CONSTRAINT chk_facility_type
    CHECK (
        Facility_Type IN (
            'Branch',
            'Hub',
            'Delivery Centre'
        )
    )
);


-- 4. STAFF MEMBER

CREATE TABLE Staff_Member (
    Staff_ID VARCHAR(20) PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Role VARCHAR(30) NOT NULL,
    Phone VARCHAR(15) NOT NULL,
    Licence_No VARCHAR(50),
    Facility_ID VARCHAR(20) NOT NULL,

    CONSTRAINT fk_staff_facility
    FOREIGN KEY (Facility_ID)
    REFERENCES Logistics_Facility(Facility_ID)
    ON DELETE RESTRICT,

    CONSTRAINT chk_driver_licence
    CHECK (
        (Role = 'Driver' AND Licence_No IS NOT NULL)
        OR (Role <> 'Driver')
    )
);


-- 5. TRANSPORT VEHICLE

CREATE TABLE Transport_Vehicle (
    Registration_No VARCHAR(20) PRIMARY KEY,
    Vehicle_Type VARCHAR(30) NOT NULL,
    Model VARCHAR(50) NOT NULL,
    Load_Capacity DECIMAL(10,2) NOT NULL,
    Availability_Status VARCHAR(20) NOT NULL DEFAULT 'Available',

    CONSTRAINT chk_positive_capacity
    CHECK (Load_Capacity > 0),

    CONSTRAINT chk_vehicle_status
    CHECK (
        Availability_Status IN (
            'Available',
            'On Trip',
            'Maintenance'
        )
    )
);


-- 6. TRANSIT TRIP

CREATE TABLE Transit_Trip (
    Trip_ID VARCHAR(20) PRIMARY KEY,
    Registration_No VARCHAR(20) NOT NULL,
    Departure_Time DATETIME NOT NULL,
    Expected_Arrival DATETIME NOT NULL,
    Actual_Arrival DATETIME,
    Distance_Km DECIMAL(8,2) NOT NULL,

    CONSTRAINT fk_trip_vehicle
    FOREIGN KEY (Registration_No)
    REFERENCES Transport_Vehicle(Registration_No)
    ON DELETE RESTRICT,

    CONSTRAINT chk_expected_arrival
    CHECK (Expected_Arrival > Departure_Time),

    CONSTRAINT chk_actual_arrival
    CHECK (
        Actual_Arrival IS NULL
        OR Actual_Arrival >= Departure_Time
    ),

    CONSTRAINT chk_positive_distance
    CHECK (Distance_Km > 0)
);


-- 7. SHIPMENT

CREATE TABLE Shipment (
    Waybill_No VARCHAR(30) PRIMARY KEY,
    Sender_ID VARCHAR(20) NOT NULL,
    Recipient_ID VARCHAR(20) NOT NULL,

    Weight DECIMAL(8,2) NOT NULL,
    Length DECIMAL(8,2) NOT NULL,
    Width DECIMAL(8,2) NOT NULL,
    Height DECIMAL(8,2) NOT NULL,

    Contents TEXT NOT NULL,
    Declared_Value DECIMAL(12,2) NOT NULL DEFAULT 0.00,

    Chargeable_Weight DECIMAL(8,2)
    GENERATED ALWAYS AS (
        GREATEST(
            Weight,
            (Length * Width * Height) / 5000.0
        )
    ) STORED,

    CONSTRAINT fk_shipment_sender
    FOREIGN KEY (Sender_ID)
    REFERENCES Customer(Customer_ID)
    ON DELETE RESTRICT,

    CONSTRAINT fk_shipment_recipient
    FOREIGN KEY (Recipient_ID)
    REFERENCES Customer(Customer_ID)
    ON DELETE RESTRICT,

    CONSTRAINT chk_positive_weight
    CHECK (Weight > 0),

    CONSTRAINT chk_positive_dimensions
    CHECK (
        Length > 0
        AND Width > 0
        AND Height > 0
    ),

    CONSTRAINT chk_positive_value
    CHECK (Declared_Value >= 0)
);


-- 8. PAYMENT RECORD

CREATE TABLE Payment_Record (
    Receipt_No VARCHAR(30) PRIMARY KEY,
    Waybill_No VARCHAR(30) NOT NULL UNIQUE,
    Amount DECIMAL(10,2) NOT NULL,
    Paid_On DATETIME NOT NULL,
    Method VARCHAR(30) NOT NULL,
    Payment_Status VARCHAR(20) NOT NULL,

    CONSTRAINT fk_payment_shipment
    FOREIGN KEY (Waybill_No)
    REFERENCES Shipment(Waybill_No)
    ON DELETE RESTRICT,

    CONSTRAINT chk_positive_amount
    CHECK (Amount >= 0),

    CONSTRAINT chk_payment_status
    CHECK (
        Payment_Status IN (
            'Pending',
            'Paid',
            'Failed',
            'Refunded'
        )
    ),

    CONSTRAINT chk_payment_method
    CHECK (
        Method IN (
            'Cash',
            'Card',
            'UPI',
            'Net Banking'
        )
    )
);


-- 9. TRACKING UPDATE

CREATE TABLE Tracking_Update (
    Waybill_No VARCHAR(30) NOT NULL,
    Update_Sequence INT NOT NULL,
    Event_Time DATETIME NOT NULL,
    Location VARCHAR(100) NOT NULL,
    Status VARCHAR(50) NOT NULL,
    Remarks TEXT,

    PRIMARY KEY (Waybill_No, Update_Sequence),

    CONSTRAINT fk_tracking_shipment
    FOREIGN KEY (Waybill_No)
    REFERENCES Shipment(Waybill_No)
    ON DELETE CASCADE
);


-- 10. FACILITY SHIPMENT HANDLING

CREATE TABLE Facility_Shipment_Handling (
    Facility_ID VARCHAR(20) NOT NULL,
    Waybill_No VARCHAR(30) NOT NULL,
    Scan_In DATETIME NOT NULL,
    Scan_Out DATETIME,

    PRIMARY KEY (Facility_ID, Waybill_No, Scan_In),

    CONSTRAINT fk_handling_facility
    FOREIGN KEY (Facility_ID)
    REFERENCES Logistics_Facility(Facility_ID)
    ON DELETE RESTRICT,

    CONSTRAINT fk_handling_shipment
    FOREIGN KEY (Waybill_No)
    REFERENCES Shipment(Waybill_No)
    ON DELETE CASCADE,

    CONSTRAINT chk_scan_order
    CHECK (
        Scan_Out IS NULL
        OR Scan_Out >= Scan_In
    )
);


-- 11. TRIP SHIPMENT ASSIGNMENT

CREATE TABLE Trip_Shipment_Assignment (
    Trip_ID VARCHAR(20) NOT NULL,
    Waybill_No VARCHAR(30) NOT NULL,
    Load_Condition VARCHAR(50) NOT NULL DEFAULT 'Intact',
    Damage_Flag BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (Trip_ID, Waybill_No),

    CONSTRAINT fk_assignment_trip
    FOREIGN KEY (Trip_ID)
    REFERENCES Transit_Trip(Trip_ID)
    ON DELETE RESTRICT,

    CONSTRAINT fk_assignment_shipment
    FOREIGN KEY (Waybill_No)
    REFERENCES Shipment(Waybill_No)
    ON DELETE RESTRICT
);


-- ============================================================
-- PHASE 3: INSERT ORIGINAL SAMPLE DATA
-- ============================================================


-- CUSTOMER DATA

INSERT INTO Customer
(Customer_ID, First_Name, Last_Name, Email, Address)
VALUES
('CUST-101', 'Aarav', 'Sharma',
 'aarav.sharma@example.com', 'House 42, Civil Lines, Patiala'),

('CUST-102', 'Simran', 'Kaur',
 'simran.kaur@example.com', 'Sector 22, Chandigarh Road, Ludhiana'),

('CUST-103', 'Rohan', 'Verma',
 'rohan.verma@example.com', 'Street 5, Model Town, Jalandhar'),

('CUST-104', 'Ananya', 'Gupta',
 'ananya.gupta@example.com', 'Near Bus Stand, Ambala Cantt');


-- CUSTOMER PHONE DATA

INSERT INTO Customer_Phone
(Customer_ID, Phone_Number)
VALUES
('CUST-101', '9876543210'),
('CUST-102', '9123456789'),
('CUST-103', '9988776655'),
('CUST-104', '9811223344');


-- FACILITY DATA

INSERT INTO Logistics_Facility
(Facility_ID, Facility_Name, Facility_Type, Contact_No, Address)
VALUES
('FAC-501', 'Patiala Express Branch', 'Branch',
 '+91-175-220100', 'Rajpura Road, Patiala'),

('FAC-502', 'Ludhiana Sorting Centre', 'Hub',
 '+91-161-240500', 'Industrial Area B, Ludhiana');


-- VEHICLE DATA

INSERT INTO Transport_Vehicle
(Registration_No, Vehicle_Type, Model,
 Load_Capacity, Availability_Status)
VALUES
('PB-65-AX-1001', 'Heavy Container Truck',
 'Tata LPT 3518', 16000.00, 'On Trip'),

('PB-11-BZ-2002', 'Medium Freight Van',
 'Mahindra Supro', 1500.00, 'On Trip');


-- TRANSIT TRIP DATA

INSERT INTO Transit_Trip
(Trip_ID, Registration_No, Departure_Time,
 Expected_Arrival, Actual_Arrival, Distance_Km)
VALUES
('TRIP-901', 'PB-65-AX-1001',
 '2026-10-12 10:00:00',
 '2026-10-12 16:00:00',
 '2026-10-12 15:45:00', 95.50),

('TRIP-902', 'PB-11-BZ-2002',
 '2026-10-13 08:30:00',
 '2026-10-13 14:30:00',
 '2026-10-13 14:15:00', 110.00);


-- SHIPMENT DATA

INSERT INTO Shipment
(Waybill_No, Sender_ID, Recipient_ID,
 Weight, Length, Width, Height,
 Contents, Declared_Value)
VALUES
('WB-800101', 'CUST-101', 'CUST-103',
 2.50, 20.00, 15.00, 10.00,
 'Electronics: Wireless Headphones', 3500.00),

('WB-800102', 'CUST-102', 'CUST-104',
 12.00, 40.00, 30.00, 25.00,
 'Industrial Machinery Spare Parts', 25000.00);


-- PAYMENT DATA

INSERT INTO Payment_Record
(Receipt_No, Waybill_No, Amount, Paid_On,
 Method, Payment_Status)
VALUES
('REC-7001', 'WB-800101', 320.00,
 '2026-10-12 09:30:00', 'UPI', 'Paid'),

('REC-7002', 'WB-800102', 1850.00,
 '2026-10-13 08:00:00', 'Card', 'Paid');


-- TRACKING DATA

INSERT INTO Tracking_Update
(Waybill_No, Update_Sequence, Event_Time,
 Location, Status, Remarks)
VALUES
('WB-800101', 1, '2026-10-12 10:30:00',
 'Patiala Express Branch', 'Booked',
 'Initial parcel scan at origin branch'),

('WB-800101', 2, '2026-10-12 12:00:00',
 'Patiala Highway Transit', 'In Transit',
 'Loaded onto container truck'),

('WB-800101', 3, '2026-10-12 15:45:00',
 'Patiala Express Branch', 'Delivered',
 'Handed over to recipient successfully'),

('WB-800102', 1, '2026-10-13 09:00:00',
 'Ludhiana Sorting Centre', 'Booked',
 'Received at sorting hub'),

('WB-800102', 2, '2026-10-13 14:15:00',
 'Ludhiana Sorting Centre', 'In Transit',
 'Dispatched for regional distribution');


-- TRIP SHIPMENT ASSIGNMENT DATA

INSERT INTO Trip_Shipment_Assignment
(Trip_ID, Waybill_No, Load_Condition, Damage_Flag)
VALUES
('TRIP-901', 'WB-800101', 'Intact', FALSE),
('TRIP-902', 'WB-800102', 'Intact', FALSE);


-- ============================================================
-- PHASE 4: SUPPORTING TABLES
-- ============================================================


-- 12. TRIP PERFORMANCE REPORT

CREATE TABLE Trip_Performance_Report (
    Report_ID INT AUTO_INCREMENT PRIMARY KEY,
    Trip_ID VARCHAR(20) NOT NULL,
    Registration_No VARCHAR(20) NOT NULL,
    Delay_Minutes INT NOT NULL DEFAULT 0,
    Performance_Status VARCHAR(30) NOT NULL,
    Report_AsOf DATETIME NOT NULL,
    Generated_On DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_report_trip
    FOREIGN KEY (Trip_ID)
    REFERENCES Transit_Trip(Trip_ID)
    ON DELETE CASCADE
);


-- 13. CUSTOMER TIER REPORT

CREATE TABLE Customer_Tier_Report (
    Report_ID INT AUTO_INCREMENT PRIMARY KEY,
    Customer_ID VARCHAR(20) NOT NULL,
    Full_Name VARCHAR(101) NOT NULL,
    Shipments_Sent INT NOT NULL DEFAULT 0,
    Total_Paid DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    Loyalty_Tier VARCHAR(20) NOT NULL,
    Generated_On DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_tier_customer
    FOREIGN KEY (Customer_ID)
    REFERENCES Customer(Customer_ID)
    ON DELETE CASCADE
);


-- 14. PAYMENT AUDIT LOG

CREATE TABLE Payment_Audit_Log (
    Audit_ID INT AUTO_INCREMENT PRIMARY KEY,
    Receipt_No VARCHAR(30) NOT NULL,
    Waybill_No VARCHAR(30) NOT NULL,
    Old_Status VARCHAR(20) NOT NULL,
    New_Status VARCHAR(20) NOT NULL,
    Old_Amount DECIMAL(10,2) NOT NULL,
    New_Amount DECIMAL(10,2) NOT NULL,
    Changed_By VARCHAR(100) NOT NULL,
    Changed_On DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- PHASE 4: ADDITIONAL SAMPLE DATA
-- ============================================================


-- ADDITIONAL CUSTOMER

INSERT INTO Customer
(Customer_ID, First_Name, Last_Name, Email, Address)
VALUES
('CUST-105', 'Karan', 'Mehta',
 'karan.mehta@example.com', 'Phase 7, Mohali');


INSERT INTO Customer_Phone
(Customer_ID, Phone_Number)
VALUES
('CUST-105', '9876501234');


-- ADDITIONAL VEHICLES

INSERT INTO Transport_Vehicle
(Registration_No, Vehicle_Type, Model,
 Load_Capacity, Availability_Status)
VALUES
('PB-20-EF-4004', 'Light Cargo Truck',
 'Tata Intra V30', 1000.00, 'On Trip'),

('PB-10-GH-5005', 'Mini Van',
 'Maruti Eeco Cargo', 500.00, 'Maintenance'),

('PB-30-IJ-6006', 'Light Cargo Truck',
 'Mahindra Jeeto', 1000.00, 'Available');


-- ADDITIONAL TRANSIT TRIPS

INSERT INTO Transit_Trip
(Trip_ID, Registration_No, Departure_Time,
 Expected_Arrival, Actual_Arrival, Distance_Km)
VALUES
('TRIP-903', 'PB-20-EF-4004',
 '2026-10-16 09:00:00',
 '2026-10-16 15:00:00', NULL, 120.00),

('TRIP-904', 'PB-11-BZ-2002',
 '2026-10-14 08:00:00',
 '2026-10-14 14:00:00',
 '2026-10-14 14:40:00', 105.00),

('TRIP-905', 'PB-65-AX-1001',
 '2026-10-15 07:00:00',
 '2026-10-15 13:00:00',
 '2026-10-15 16:30:00', 210.00),

('TRIP-906', 'PB-10-GH-5005',
 '2026-10-17 09:00:00',
 '2026-10-17 12:00:00', NULL, 45.00),

('TRIP-907', 'PB-30-IJ-6006',
 '2026-10-19 08:00:00',
 '2026-10-19 14:00:00', NULL, 95.00);


-- ADDITIONAL SHIPMENTS

INSERT INTO Shipment
(Waybill_No, Sender_ID, Recipient_ID,
 Weight, Length, Width, Height,
 Contents, Declared_Value)
VALUES
('WB-800103', 'CUST-101', 'CUST-102',
 600.00, 100.00, 80.00, 60.00,
 'Industrial Generator Set', 85000.00),

('WB-800104', 'CUST-104', 'CUST-103',
 450.00, 90.00, 70.00, 50.00,
 'Printing Press Parts', 40000.00);


-- ADDITIONAL PAYMENTS

INSERT INTO Payment_Record
(Receipt_No, Waybill_No, Amount, Paid_On,
 Method, Payment_Status)
VALUES
('REC-7003', 'WB-800103', 10071.30,
 '2026-10-15 16:00:00', 'Net Banking', 'Paid'),

('REC-7004', 'WB-800104', 7150.80,
 '2026-10-16 08:10:00', 'Cash', 'Pending');


-- ADDITIONAL TRACKING UPDATES

INSERT INTO Tracking_Update
(Waybill_No, Update_Sequence, Event_Time,
 Location, Status, Remarks)
VALUES
('WB-800103', 1, '2026-10-15 16:30:00',
 'Patiala Express Branch', 'Booked',
 'Heavy cargo booked at origin branch'),

('WB-800104', 1, '2026-10-16 08:15:00',
 'Ludhiana Sorting Centre', 'Booked',
 'Booked at sorting centre');


-- ADDITIONAL TRIP ASSIGNMENTS

INSERT INTO Trip_Shipment_Assignment
(Trip_ID, Waybill_No, Load_Condition, Damage_Flag)
VALUES
('TRIP-903', 'WB-800104', 'Intact', FALSE),
('TRIP-907', 'WB-800103', 'Intact', FALSE);


-- ============================================================
-- VERIFICATION
-- ============================================================


-- SHOW ALL DATABASE TABLES

SHOW TABLES;


-- CHECK CORE TABLE RECORD COUNTS

SELECT 'Customer' AS Table_Name, COUNT(*) AS Row_Count
FROM Customer

UNION ALL

SELECT 'Transport_Vehicle', COUNT(*)
FROM Transport_Vehicle

UNION ALL

SELECT 'Transit_Trip', COUNT(*)
FROM Transit_Trip

UNION ALL

SELECT 'Shipment', COUNT(*)
FROM Shipment

UNION ALL

SELECT 'Payment_Record', COUNT(*)
FROM Payment_Record

UNION ALL

SELECT 'Trip_Shipment_Assignment', COUNT(*)
FROM Trip_Shipment_Assignment;


-- VERIFY AUTOMATIC CHARGEABLE WEIGHT

SELECT
    Waybill_No,
    Weight,
    Length,
    Width,
    Height,
    Chargeable_Weight
FROM Shipment;


-- QUERY 1: ACTIVE PARCEL TRANSIT & VEHICLE ASSIGNMENT

SELECT
    s.Waybill_No,
    s.Contents,
    s.Weight AS Actual_Weight_Kg,
    s.Chargeable_Weight,
    t.Trip_ID,
    v.Registration_No,
    v.Vehicle_Type,
    tsa.Load_Condition,
    tsa.Damage_Flag

FROM Shipment s

JOIN Trip_Shipment_Assignment tsa
ON s.Waybill_No = tsa.Waybill_No

JOIN Transit_Trip t
ON tsa.Trip_ID = t.Trip_ID

JOIN Transport_Vehicle v
ON t.Registration_No = v.Registration_No

ORDER BY s.Waybill_No;


-- QUERY 2: END-TO-END SHIPMENT AUDIT & PAYMENT RECONCILIATION

SELECT
    s.Waybill_No,

    CONCAT(snd.First_Name, ' ', snd.Last_Name)
    AS Sender_Name,

    CONCAT(rec.First_Name, ' ', rec.Last_Name)
    AS Recipient_Name,

    p.Receipt_No,
    p.Amount,
    p.Payment_Status,

    tu.Update_Sequence,
    tu.Status AS Current_Status,
    tu.Location,
    tu.Event_Time

FROM Shipment s

JOIN Customer snd
ON s.Sender_ID = snd.Customer_ID

JOIN Customer rec
ON s.Recipient_ID = rec.Customer_ID

JOIN Payment_Record p
ON s.Waybill_No = p.Waybill_No

JOIN Tracking_Update tu
ON s.Waybill_No = tu.Waybill_No

WHERE tu.Update_Sequence = (
    SELECT MAX(sub.Update_Sequence)
    FROM Tracking_Update sub
    WHERE sub.Waybill_No = s.Waybill_No
)

ORDER BY s.Waybill_No;


-- ============================================================
-- END OF DATABASE SETUP
-- ============================================================

SELECT 'COURIER DATABASE CREATED SUCCESSFULLY'
AS Final_Message;


USE courier_tracking_db;

SHOW TABLES;

SELECT COUNT(*) AS Total_Tables
FROM information_schema.tables
WHERE table_schema = 'courier_tracking_db';
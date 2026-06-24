
-- Set up database
USE master;
GO
IF EXISTS (SELECT name FROM sys.databases WHERE name = N'CoastAndCanopy')
BEGIN
    ALTER DATABASE CoastAndCanopy SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE CoastAndCanopy;
END
GO

CREATE DATABASE CoastAndCanopy;
GO
USE CoastAndCanopy;
GO

-- Drop existing Procedures
DROP PROCEDURE IF EXISTS 
    InitialiseDatabase, 
    PopulateDatabase, 
    Transaction_A, 
    Transaction_B, 
    Transaction_C, 
    Transaction_D, 
    Transaction_E, 
    Transaction_F, 
    Transaction_G, 
    Transaction_H, 
    Transaction_I, 
    Transaction_J;
GO

-- Initialisation Procedures
CREATE PROCEDURE InitialiseDatabase
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION
        PRINT 'Initialising database...';
        -- DROP TABLES
        DROP TABLE IF EXISTS 
            AssignmentAction,       Reading,        PartInstallation, 
            Part,                   Supplier,       HARVMaintenance, 
            HARVBuild,              HARVAssignment, invoice, 
            SubscriptionInstance,   Subscriber,     BankDetails, 
            Worker,                 Contact,        ZoneBoundaryMarker, 
            Zone,                   Service,        Subscription, 
            HARV;

        -- CREATE TABLES
        CREATE TABLE HARV (
            serialNumber            int IDENTITY PRIMARY KEY, 
            configuration           varchar(128) NOT NULL, 
            networkSettingsFilePath varchar(255) NOT NULL, 
            TuningSettingsFilePath  varchar(255) NOT NULL, 
            localStorage            image NULL
        );

        CREATE TABLE Service (
            serviceID   int IDENTITY PRIMARY KEY, 
            description varchar(2048) NOT NULL
        );

        CREATE TABLE Zone (
            zoneID int IDENTITY PRIMARY KEY
        );

        CREATE TABLE Subscription (
            type        varchar(256) PRIMARY KEY, 
            basePrice   decimal(8, 2) NOT NULL, 
            maxArea     decimal(10, 2) NULL, 
            maxZones    int NULL, 
            maxHARVs    int NULL
        );

        CREATE TABLE Contact (
            contactID   int IDENTITY PRIMARY KEY, 
            type        varchar(64) NOT NULL, 
            firstName   varchar(64) NULL, 
            lastName    varchar(64) NOT NULL, 
            address     varchar(512) NOT NULL, 
            phone       varchar(32) NOT NULL UNIQUE, 
            email       varchar(256) NOT NULL UNIQUE
        );

        CREATE TABLE Worker (
            workerID            int IDENTITY PRIMARY KEY, 
            role                varchar(255) NOT NULL, 
            compensationAmount  decimal(10, 2) NOT NULL, 
            compensationType    varchar(256) NOT NULL, 
            ContactcontactID    int NOT NULL REFERENCES Contact(contactID)
        );

        CREATE TABLE Subscriber (
            subscriberID        int IDENTITY PRIMARY KEY, 
            ContactcontactID    int NOT NULL REFERENCES Contact(contactID)
        );

        CREATE TABLE Supplier (
            supplierID          int IDENTITY PRIMARY KEY, 
            name                varchar(256) NOT NULL, 
            ContactcontactID    int NOT NULL REFERENCES Contact(contactID)
        );

        CREATE TABLE BankDetails (
            accountNumber       varchar(32) PRIMARY KEY, 
            ContactcontactID    int NOT NULL REFERENCES Contact(contactID), 
            bankName            varchar(128) NOT NULL
        );

        CREATE TABLE SubscriptionInstance (
            subscriptionID          int IDENTITY PRIMARY KEY, 
            Subscriptiontype        varchar(256) NOT NULL REFERENCES Subscription(type), 
            SubscribersubscriberID  int NOT NULL REFERENCES Subscriber(subscriberID), 
            WorkerworkerID          int NOT NULL REFERENCES Worker(workerID), 
            contractFilePath        varchar(255) NOT NULL UNIQUE, 
            discountPercentage      decimal(5, 2) NOT NULL,
            price                   decimal(8, 2) NOT NULL,
            paymentOption           bit NOT NULL, 
            tax                     decimal(8, 2) NOT NULL, 
            startDate               date NOT NULL, 
            endDate                 date NULL
        );

        CREATE TABLE invoice (
            invoiceID                           int IDENTITY PRIMARY KEY, 
            SubscriptionInstancesubscriptionID  int NOT NULL REFERENCES SubscriptionInstance(subscriptionID), 
            documentFilePath                    varchar(255) NOT NULL UNIQUE
        );

        CREATE TABLE HARVAssignment (
            AssignmentID                        int IDENTITY PRIMARY KEY, 
            HARVserialNumber                    int NOT NULL REFERENCES HARV(serialNumber), 
            ZonezoneID                          int NOT NULL REFERENCES Zone(zoneID), 
            ServiceserviceID                    int NOT NULL REFERENCES Service(serviceID), 
            SubscriptionInstancesubscriptionID  int NOT NULL REFERENCES SubscriptionInstance(subscriptionID), 
            exclusive                           bit NOT NULL
        );

        CREATE TABLE AssignmentAction (
            HARVAssignmentAssignmentID  int NOT NULL REFERENCES HARVAssignment(AssignmentID), 
            Time datetime               NOT NULL, 
            PRIMARY KEY (HARVAssignmentAssignmentID, Time)
        );

        CREATE TABLE HARVBuild (
            HARVserialNumber    int NOT NULL REFERENCES HARV(serialNumber), 
            WorkerworkerID      int NOT NULL REFERENCES Worker(workerID), 
            buildTime           datetime NOT NULL, 
            PRIMARY KEY (HARVserialNumber, WorkerworkerID)
        );

        CREATE TABLE HARVMaintenance (
            HARVserialNumber    int NOT NULL REFERENCES HARV(serialNumber), 
            time                datetime NOT NULL, 
            WorkerworkerID      int NOT NULL REFERENCES Worker(workerID), 
            description         varchar(2048) NULL, 
            PRIMARY KEY (HARVserialNumber, time)
        );

        CREATE TABLE Part (
            serialNumber        bigint IDENTITY PRIMARY KEY, 
            purchaseDate        date NOT NULL, 
            type                varchar(256) NOT NULL, 
            cost                decimal(10, 2) NOT NULL, 
            HARVserialNumber    int NULL REFERENCES HARV(serialNumber), 
            SuppliersupplierID  int NOT NULL REFERENCES Supplier(supplierID)
        );

        CREATE TABLE PartInstallation (
            WorkerworkerID      int NOT NULL REFERENCES Worker(workerID), 
            PartserialNumber    bigint NOT NULL REFERENCES Part(serialNumber), 
            HARVserialNumber    int NOT NULL REFERENCES HARV(serialNumber), 
            installTime         datetime NOT NULL, 
            PRIMARY KEY (WorkerworkerID, PartserialNumber, HARVserialNumber, installTime)
        );

        CREATE TABLE Reading (
            HARVserialNumber    int NOT NULL REFERENCES HARV(serialNumber), 
            time                datetime NOT NULL, 
            longitude           decimal(9, 6) NOT NULL, 
            latitude            decimal(8, 6) NOT NULL, 
            altitude            decimal(8, 2) NOT NULL, 
            temperature         decimal(5, 2) NULL, 
            spectral            image NULL, 
            camera              image NULL, 
            light               decimal(8, 2) NULL, 
            humidity            decimal(5, 2) NULL, 
            turbidity           decimal(5, 2) NULL, 
            salinity            bigint NULL, 
            PRIMARY KEY (HARVserialNumber, time, longitude, latitude, altitude)
        );

        CREATE TABLE ZoneBoundaryMarker (
            ZonezoneID  int NOT NULL REFERENCES Zone(zoneID), 
            [order]     int NOT NULL, 
            longitude   decimal(9, 6) NOT NULL, 
            latitude    decimal(8, 6) NOT NULL, 
            PRIMARY KEY (ZonezoneID, [order])
        );

        -- Create Indexes
        -- optimise assignment lookups
        CREATE NONCLUSTERED INDEX IX_HARVAssignment_SubscriptionInstance
        ON HARVAssignment (SubscriptionInstancesubscriptionID)
        INCLUDE (HARVserialNumber, ZonezoneID, ServiceserviceID);
        -- Optimise customer data loading
        CREATE NONCLUSTERED INDEX IX_SubscriptionInstance_Subscriber
        ON SubscriptionInstance (SubscribersubscriberID)
        INCLUDE (Subscriptiontype, startDate, endDate, price);

        COMMIT TRANSACTION;
        PRINT 'Database initialisation successful.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        PRINT 'Am error occured during initialisation.';
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE PopulateDatabase
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION
        PRINT 'Populating database...';
        -- INSERT DATA
        
        -- HARV
        INSERT INTO HARV (configuration, networkSettingsFilePath, TuningSettingsFilePath, localStorage) VALUES
            ('FixedWing-Reconnaissance ',   '/etc/harv/net_01.json', '/etc/harv/tune_01.json', NULL),
            ('FixedWing-Reconnaissance ',   '/etc/harv/net_01.json', '/etc/harv/tune_01.json', NULL),
            ('QuadCopter-Surveying',        '/etc/harv/net_02.json', '/etc/harv/tune_02.json', NULL),
            ('QuadCopter-Surveying',        '/etc/harv/net_02.json', '/etc/harv/tune_02.json', NULL),
            ('QuadCopter-Surveying',        '/etc/harv/net_02.json', '/etc/harv/tune_02.json', NULL),
            ('QuadCopter-Surveying',        '/etc/harv/net_02.json', '/etc/harv/tune_02.json', NULL),
            ('QuadCopter-Spraying',         '/etc/harv/net_03.json', '/etc/harv/tune_03.json', NULL),
            ('Rover-Security',              '/etc/harv/net_04.json', '/etc/harv/tune_04.json', NULL),
            ('Rover-Security',              '/etc/harv/net_04.json', '/etc/harv/tune_04.json', NULL),
            ('Sub-Surveying',               '/etc/harv/net_05.json', '/etc/harv/tune_05.json', NULL);

        -- Service
        INSERT INTO Service (description) VALUES
            ('Crop Surveilance'),
            ('Soil Moisture Monitoring'),
            ('Perimeter Security Sweep'),
            ('Bathymetry Survey'),
            ('Weed Precision Spraying');

        -- Zone (Primary key only so default value)
        INSERT INTO Zone DEFAULT VALUES;
        INSERT INTO Zone DEFAULT VALUES;
        INSERT INTO Zone DEFAULT VALUES;
        INSERT INTO Zone DEFAULT VALUES;
        INSERT INTO Zone DEFAULT VALUES;

        -- Subscription Types
        INSERT INTO Subscription (type, basePrice, maxArea, maxZones, maxHARVs) VALUES
            -- Standard: 1 Zone, 1 HARV, Max 10 Hectares
            ('Standard', 149.99, 10.00, 1, 1),
            -- Silver: 1 Zone, 3 HARVs, Max 30 Hectares
            ('Silver', 249.99, 30.00, 1, 3),
            -- Gold: 3 Zones, 3 HARVs, Max 100 Hectares
            ('Gold', 449.99, 100.00, 3, 3),
            -- Platinum: Negotiated price, unlimited/as required
            ('Platinum', 1200.00, NULL, NULL, NULL),
            -- Super Platinum: Negotiated price, unlimited/as required
            ('Super Platinum', 2500.00, NULL, NULL, NULL);

        -- Contact Details
        INSERT INTO Contact (type, firstName, lastName, address, phone, email) VALUES    
            -- Workers
            ('Worker', 'Alex',  'Green',    '12 Orchard Rd, Auckland',          '021-555-0101', 'a.green@cc-internal.com'),
            ('Worker', 'Jordan', 'Taylor',  '45 Ponsonby Rd, Auckland',         '021-555-0102', 'j.taylor@cc-internal.com'),
            ('Worker', 'Morgan', 'Bailey',  '88 Lambton Quay, Wellington',      '022-555-0103', 'm.bailey@cc-internal.com'),
            ('Worker', 'Taylor', 'Casey',   '101 Willis St, Wellington',        '022-555-0104', 't.casey@cc-internal.com'),
            ('Worker', 'Skyler', 'Rowan',   '14 Riccarton Rd, Christchurch',    '027-555-0105', 's.rowan@cc-internal.com'),
            ('Worker', 'Pat', 'Finley',     '202 Colombo St, Christchurch',     '027-555-0106', 'p.finley@cc-internal.com'),
            ('Worker', 'Chris', 'Gale',     '7 Victoria St, Hamilton',          '021-555-0107', 'c.gale@contractor-net.com'),
            ('Worker', 'Sam', 'Jules',      '91 Grey St, Hamilton',             '021-555-0108', 's.jules@contractor-net.com'),
            ('Worker', 'Terry', 'Reese',    '55 George St, Dunedin',            '029-555-0109', 't.reese@contractor-net.com'),
            ('Worker', 'Robin', 'Lane',     '118 Moray Pl, Dunedin',            '029-555-0110', 'r.lane@contractor-net.com'),

            -- Subscribers
            ('Subscriber', NULL, 'Farm Fields Ltd', 'RDI, Matamata',                '021-555-0201', 'Tim@farmfields.co.nz'),    
            ('Subscriber', 'Terry', 'Smith',        'RD2, Te Awamutu',              '021-555-0202', 'Terry@farmfields.co.nz'),
            ('Subscriber', 'Jessica', 'Harrison',   'State Highway 1, Cambridge',   '022-555-0203', 'Jessica@cropgrowers.net'),
            ('Subscriber', 'Tyler', 'Richards',     'RD3, Ashburton',               '027-555-0204', 'Tyler@cropgrowers.net'),
            ('Subscriber', 'James', 'Lawless',      'Line Rd, Methven',             '027-555-0205', 'James@agriholdings.co.nz'),
            ('Subscriber', 'Bill', 'Ham',           'Gore Highway, Invercargill',   '029-555-0206', 'Bill@agriholdings.co.nz'),
            ('Subscriber', 'Tina', 'Hill',          'RD5, Hastings',                '021-555-0207', 'Tina@highlandag.co.nz'),
            ('Subscriber', 'Jess', 'Lawrence',      'Taihape Rd, Napier',           '021-555-0208', 'Jess@highlandag.co.nz'),
            ('Subscriber', 'Louise', 'White',       'Main North Rd, Nelson',        '023-555-0209', 'Loise@coastalpastures.co.nz'),
            ('Subscriber', 'John', 'Dark',          'Blenheim Road, Renwick',       '023-555-0210', 'John@canopycultivation.co.nz'),

            -- Suppliers
            ('Supplier', NULL, 'Apex Parts Corp',       '10 Penrose Rd, Auckland',          '09-555-0301', 'supply@apexparts.co.nz'),
            ('Supplier', NULL, 'Base Robotics Ltd',     '22 Industry Rd, Auckland',         '09-555-0302', 'orders@baserobotics.co.nz'),
            ('Supplier', NULL, 'Core Component Co',     '45 Seaview Rd, Lower Hutt',        '04-555-0303', 'sales@corecomp.co.nz'),
            ('Supplier', NULL, 'Delta Dynamic Supply',  '88 Petone Esplanade, Lower Hutt',  '04-555-0304', 'team@deltadynamics.co.nz'),
            ('Supplier', NULL, 'Eco Engine Solutions',  '112 Hornby Way, Christchurch',     '03-555-0305', 'b2b@ecoengine.co.nz'),
            ('Supplier', NULL, 'Flux Manufacturing',    '404 Wigram Rd, Christchurch',      '03-555-0306', 'rfq@fluxman.co.nz'),
            ('Supplier', NULL, 'Gearbox Systems Inc',   '505 Te Rapa Rd, Hamilton',         '07-555-0307', 'support@gearboxsys.co.nz'),
            ('Supplier', NULL, 'Hydro Thruster Corp',   '99 Port Rd, Whangarei',            '09-555-0308', 'marine@hydrothruster.co.nz'),
            ('Supplier', NULL, 'Ironclad Castings',     '12 Foundry Rd, Taupo',             '07-555-0309', 'intake@ironcladcast.co.nz'),
            ('Supplier', NULL, 'Jetstream Pneumatics',  '33 Airport Rd, Palmerston North',  '06-555-0310', 'parts@jetstreampneu.co.nz');
        
        -- Worker
        INSERT INTO Worker (role, compensationAmount, compensationType, ContactcontactID) VALUES    
            ('Salesperson',                 24.50,      'Hourly', 1),
            ('Salesperson',                 26.00,      'Hourly', 2),
            ('Director',                    165000.00,  'Salary', 3),
            ('Director',                    170000.00,  'Salary', 4),
            ('Administrative Executive',    92000.00,   'Salary', 5),
            ('Technical Engineer',          48.00,      'Hourly', 6),
            ('Third-Party Maintainer',      38.00,      'Hourly', 7),
            ('Third-Party Maintainer',      38.00,      'Hourly', 8),
            ('Third-Party Maintainer',      40.00,      'Hourly', 9),
            ('Third-Party Maintainer',      35.00,      'Hourly', 10);

        -- Subscriber
        INSERT INTO Subscriber (ContactcontactID) VALUES 
            (11),
            (12),
            (13),
            (14),
            (15),
            (16),
            (17),
            (18),
            (19),
            (20);

        -- Supplier
        INSERT INTO Supplier (name, ContactcontactID) VALUES    
            ('Apex Parts Corp',         21),
            ('Base Robotics Ltd',       22),
            ('Core Component Co',       23),
            ('Delta Dynamic Supply',    24),
            ('Eco Engine Solutions',    25),
            ('Flux Manufacturing',      26),
            ('Gearbox Systems Inc',     27),
            ('Hydro Thruster Corp',     28),
            ('Ironclad Castings',       29),
            ('Jetstream Pneumatics',    30);

        -- BankDetails
        INSERT INTO BankDetails (accountNumber, ContactcontactID, bankName) VALUES    
            -- Workers Bank Details (Payrolls out)
            ('01-0123-4567890-00', 1, 'ANZ'),
            ('02-0234-5678901-00', 2, 'BNZ'),
            ('03-0345-6789012-00', 3, 'ASB'),
            ('06-0456-7890123-00', 4, 'Westpac'),
            ('38-0567-8901234-00', 5, 'Kiwibank'),
            ('01-0678-9012345-00', 6, 'ANZ'),
            ('02-0789-0123456-00', 7, 'BNZ'),
            ('03-0890-1234567-00', 8, 'ASB'),
            ('06-0901-2345678-00', 9, 'Westpac'),
            ('38-1012-3456789-00', 10, 'Kiwibank'),

            -- Subscribers Bank Details (Direct Debits in)
            ('01-2211-1234567-00', 11, 'ANZ'),
            ('02-3322-2345678-00', 12, 'BNZ'),
            ('03-4433-3456789-00', 13, 'ASB'),
            ('06-5544-4567890-00', 14, 'Westpac'),
            ('38-6655-5678901-00', 15, 'Kiwibank'),
            ('01-7766-6789012-00', 16, 'ANZ'),
            ('02-8877-7890123-00', 17, 'BNZ'),
            ('03-9988-8901234-00', 18, 'ASB'),
            ('06-1100-9012345-00', 19, 'Westpac'),
            ('38-2211-0123456-00', 20, 'Kiwibank'),

            -- Suppliers Bank Details (B2B Accounts payable)
            ('01-4433-1111111-00', 21, 'ANZ'),
            ('02-5544-2222222-00', 22, 'BNZ'),
            ('03-6655-3333333-00', 23, 'ASB '),
            ('06-7766-4444444-00', 24, 'Westpac'),
            ('38-8877-5555555-00', 25, 'Kiwibank'),
            ('01-9988-6666666-00', 26, 'ANZ'),
            ('02-1100-7777777-00', 27, 'BNZ'),
            ('03-2211-8888888-00', 28, 'ASB '),
            ('06-3322-9999999-00', 29, 'Westpac'),
            ('38-4433-0000000-00', 30, 'Kiwibank');

        -- SubscriptionInstance
        INSERT INTO SubscriptionInstance (Subscriptiontype, SubscribersubscriberID, WorkerworkerID, contractFilePath, discountPercentage, price, paymentOption, tax, startDate, endDate) VALUES
            ('Standard',       1,  1, '/contracts/c_001.pdf', 0.00,  149.99,  1, 22.50,  '2026-01-01', '2026-12-31'),
            ('Standard',       2,  2, '/contracts/c_002.pdf', 10.00, 134.99,  0, 20.25,  '2026-01-15', '2027-01-14'),
            ('Standard',       3,  1, '/contracts/c_003.pdf', 0.00,  149.99,  1, 22.50,  '2026-02-01', NULL),
            ('Gold',           4,  2, '/contracts/c_004.pdf', 0.00,  449.99,  1, 67.50,  '2026-02-15', NULL),
            ('Gold',           5,  1, '/contracts/c_005.pdf', 10.00, 404.99,  0, 60.75,  '2026-03-01', '2027-02-28'),
            ('Silver',         6,  2, '/contracts/c_006.pdf', 0.00,  249.99,  1, 37.50,  '2026-03-10', NULL),
            ('Platinum',       7,  5, '/contracts/c_007.pdf', 5.00,  1200.00, 1, 180.00, '2026-01-10', NULL),
            ('Platinum',       8,  5, '/contracts/c_008.pdf', 12.00, 1200.00, 1, 180.00, '2026-01-20', NULL),
            ('Super Platinum', 9,  5, '/contracts/c_009.pdf', 7.00,  2500.00, 1, 375.00, '2026-04-01', NULL),
            ('Super Platinum', 10, 5, '/contracts/c_010.pdf', 5.00,  2500.00, 1, 375.00, '2026-04-15', NULL);

        -- Invoice
        INSERT INTO invoice (SubscriptionInstancesubscriptionID, documentFilePath) VALUES
            (1,  '/invoices/inv_01.pdf'), 
            (2,  '/invoices/inv_02.pdf'),
            (3,  '/invoices/inv_03.pdf'), 
            (4,  '/invoices/inv_04.pdf'),
            (5,  '/invoices/inv_05.pdf'), 
            (6,  '/invoices/inv_06.pdf'),
            (7,  '/invoices/inv_07.pdf'), 
            (8,  '/invoices/inv_08.pdf'),
            (9,  '/invoices/inv_09.pdf'), 
            (10, '/invoices/inv_10.pdf');

        -- HARVAssignment
        INSERT INTO HARVAssignment (HARVserialNumber, ZonezoneID, ServiceserviceID, SubscriptionInstancesubscriptionID, exclusive) VALUES
            (1,  1, 1, 1,  0), -- Standard
            (2,  2, 2, 2,  0), -- Standard
            (3,  3, 1, 3,  0), -- Standard
            (4,  4, 5, 4,  0), -- Gold allocation 1
            (5,  4, 2, 4,  0), -- Gold allocation 2
            (6,  4, 3, 4,  0), -- Gold allocation 3
            (7,  5, 1, 7,  0), -- Platinum
            (8,  5, 4, 8,  0), -- Platinum
            (9,  1, 5, 9,  1), -- Super Platinum
            (10, 2, 2, 10, 1); -- Super Platinum

        -- AssignmentAction
        INSERT INTO AssignmentAction (HARVAssignmentAssignmentID, Time) VALUES
            (1,  '2026-06-14 08:00:00'), 
            (2,  '2026-06-23 09:15:00'),
            (3,  '2026-06-23 10:00:00'), 
            (4,  '2026-06-23 11:30:00'),
            (5,  '2026-06-23 12:45:00'), 
            (6,  '2026-06-23 14:00:00'),
            (7,  '2026-06-24 07:15:00'), 
            (8,  '2026-06-24 08:30:00'),
            (9,  '2026-06-24 09:00:00'), 
            (10, '2026-06-24 10:15:00');

        -- HARVBuild
        INSERT INTO HARVBuild (HARVserialNumber, WorkerworkerID, buildTime) VALUES
            (1,  6, '2026-05-10 14:30:00'), 
            (2,  6, '2026-05-12 11:00:00'),
            (3,  6, '2026-05-14 09:00:00'), 
            (4,  6, '2026-05-15 15:20:00'),
            (5,  6, '2026-05-18 10:15:00'), 
            (6,  6, '2026-05-19 13:45:00'),
            (7,  6, '2026-05-20 11:10:00'), 
            (8,  6, '2026-05-22 08:30:00'),
            (9,  6, '2026-05-25 16:00:00'), 
            (10, 6, '2026-05-26 10:00:00');

        -- HARVMaintenance
        INSERT INTO HARVMaintenance (HARVserialNumber, time, WorkerworkerID, description) VALUES
            (1,  '2026-06-15 08:00:00', 7,  'Routine oil filter and blade replacement.'),
            (2,  '2026-06-15 09:30:00', 7,  'Thruster calibration assembly evaluation.'),
            (3,  '2026-06-16 11:00:00', 8,  'Battery optimization cell re-balancing.'),
            (4,  '2026-06-16 13:15:00', 8,  'Spray nozzle pressure check and clear.'),
            (5,  '2026-06-17 10:00:00', 9,  'Structural chassis weld integrity check.'),
            (6,  '2026-06-17 14:30:00', 9,  'Pruning arm hydraulics line replacement.'),
            (7,  '2026-06-18 09:00:00', 10, 'Precision sensor lens cleaning sweep.'),
            (8,  '2026-06-18 11:45:00', 10, 'Drive track realignment and tensioning.'),
            (9,  '2026-06-19 08:15:00', 7,  'Firmware updating and communication log dump.'),
            (10, '2026-06-19 13:00:00', 8,  'Subsea propulsion seal gasket swap.');

        -- Part
        INSERT INTO Part (purchaseDate, type, cost, HARVserialNumber, SuppliersupplierID) VALUES
            ('2026-04-01', 'Lidar Sensor Module',         450.00, 1,    1),
            ('2026-04-02', 'Heavy Duty Drive Wheel',      120.00, 2,    2),
            ('2026-04-05', 'Aquatic Thruster Fin',        320.00, 3,    3),
            ('2026-04-10', 'Titanium Pruning Shears',      85.00, 4,    4),
            ('2026-04-12', 'Satellite Antenna Array',     580.00, 5,    5),
            ('2026-04-15', 'Precision Chemical Injector', 210.00, 6,    6),
            ('2026-04-18', 'Optical Camera Housing',       95.00, 7,    7),
            ('2026-04-20', 'Sonar Transceiver Probe',     415.00, 8,    8),
            ('2026-04-22', 'Replacement Battery Module',  750.00, 9,    9),
            ('2026-04-25', 'Pneumatic Actuator Gasket',    35.00, 10,   10);

        -- PartInstallation
        INSERT INTO PartInstallation (WorkerworkerID, PartserialNumber, HARVserialNumber, installTime) VALUES
            (7,  1,  1,  '2026-04-02 10:00:00'),
            (7,  2,  2,  '2026-04-03 11:15:00'),
            (8,  3,  3,  '2026-04-06 14:00:00'),
            (8,  4,  4,  '2026-04-11 09:30:00'),
            (9,  5,  5,  '2026-04-13 13:00:00'),
            (9,  6,  6,  '2026-04-16 10:45:00'),
            (10, 7,  7,  '2026-04-19 16:15:00'),
            (10, 8,  8,  '2026-04-21 11:00:00'),
            (7,  9,  9,  '2026-04-23 08:30:00'),
            (8,  10, 10, '2026-04-26 14:15:00');

        -- Reading
        INSERT INTO Reading (HARVserialNumber, time, longitude, latitude, altitude, temperature, spectral, camera, light, humidity, turbidity, salinity) VALUES
            -- HARV 1: Terrestrial Data Stream (1 Reading per second over 5 seconds)
            (1, '2026-06-23 12:00:01', 174.76331, -36.84851, 25.50, 24.5, NULL, NULL, 850.00, 45.2, NULL, NULL),
            (1, '2026-06-23 12:00:02', 174.76332, -36.84852, 25.50, 24.5, NULL, NULL, 850.00, 45.2, NULL, NULL),
            (1, '2026-06-23 12:00:03', 174.76333, -36.84853, 25.51, 24.5, NULL, NULL, 851.00, 45.2, NULL, NULL),
            (1, '2026-06-23 12:00:04', 174.76334, -36.84854, 25.51, 24.5, NULL, NULL, 851.00, 45.1, NULL, NULL),
            (1, '2026-06-23 12:00:05', 174.76335, -36.84855, 25.52, 24.6, NULL, NULL, 852.00, 45.1, NULL, NULL),

            -- HARV 7: Marine/Subsea Data Stream (1 Reading per second over 25 seconds)
            (7, '2026-06-23 12:35:01', 173.28401, -41.27061, -12.40, 14.5, NULL, NULL, 120.00, NULL, 3.80, 34.2),
            (7, '2026-06-23 12:35:02', 173.28402, -41.27062, -12.42, 14.5, NULL, NULL, 120.00, NULL, 3.80, 34.2),
            (7, '2026-06-23 12:35:03', 173.28403, -41.27063, -12.45, 14.5, NULL, NULL, 119.00, NULL, 3.81, 34.2),
            (7, '2026-06-23 12:35:04', 173.28404, -41.27064, -12.48, 14.4, NULL, NULL, 118.00, NULL, 3.81, 34.2),
            (7, '2026-06-23 12:35:05', 173.28405, -41.27065, -12.50, 14.4, NULL, NULL, 118.00, NULL, 3.82, 34.3);

        -- ZoneBoundaryMarker
        INSERT INTO ZoneBoundaryMarker (ZonezoneID, [order], longitude, latitude) VALUES
            -- Zone 1 Polygon (Auckland Sector)
            (1, 1, 174.7630, -36.8480),
            (1, 2, 174.7650, -36.8480),
            (1, 3, 174.7650, -36.8500),
            (1, 4, 174.7630, -36.8500),

            -- Zone 2 Polygon (Marlborough Vineyard Sector)
            (2, 1, 173.9560, -41.5120),
            (2, 2, 173.9580, -41.5120),
            (2, 3, 173.9580, -41.5140),
            (2, 4, 173.9560, -41.5140),

            -- Zone 3 Polygon (Central Otago Sector)
            (3, 1, 169.3810, -45.2410),
            (3, 2, 169.3830, -45.2410),
            (3, 3, 169.3830, -45.2430),
            (3, 4, 169.3810, -45.2430),

            -- Zone 4 Polygon (Hawkes Bay Orchard Sector)
            (4, 1, 176.8410, -39.6380),
            (4, 2, 176.8430, -39.6380),
            (4, 3, 176.8430, -39.6400),
            (4, 4, 176.8410, -39.6400),

            -- Zone 5 Polygon (Canterbury Plains Sector)
            (5, 1, 171.7440, -43.8740),
            (5, 2, 171.7460, -43.8740),
            (5, 3, 171.7460, -43.8760),
            (5, 4, 171.7440, -43.8760);

        COMMIT TRANSACTION;
        PRINT 'Database population successful.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        PRINT 'Am error occured during population.';
        THROW;
    END CATCH
END;
GO

-- CREATE Transactions

-- A. A salesperson subscribes a new standard subscription to a HARV. The transaction
-- receives the salesperson Id, a discount %, all subscriber details, and a HARV ID.
CREATE PROCEDURE Transaction_A
    @SalespersonWorkerID INT,
    @SubscriberID INT,
    @HARVSerialNumber INT,
    @ZoneID INT,
    @ServiceID INT,
    @DiscountPercentage DECIMAL(5,2),
    @ContractFilePath VARCHAR(255),
    @PaymentOption BIT,
    @Tax DECIMAL(8,2)
AS
BEGIN
    SET NOCOUNT ON;
    -- Calculated Fields
    DECLARE @BasePrice DECIMAL(8,2);
    DECLARE @FinalPrice DECIMAL(8,2);
    DECLARE @NewSubscriptionID INT;

    BEGIN TRY
        BEGIN TRANSACTION;
        PRINT 'Beginning Transaction A: Standard Subscription.';
        -- 1. Get base price
        SELECT @BasePrice = basePrice 
        FROM Subscription 
        WHERE type = 'Standard';

        -- Apply discount
        SET @FinalPrice = @BasePrice * (1.00 - (@DiscountPercentage / 100.00));

        -- 2. Insert into SubscriptionInstance using provided arguements
        INSERT INTO SubscriptionInstance (
            Subscriptiontype, 
            SubscribersubscriberID, 
            WorkerworkerID, 
            contractFilePath, 
            discountPercentage,
            price, 
            paymentOption, 
            tax, 
            startDate, 
            endDate
        )
        VALUES (
            'Standard', 
            @SubscriberID,
            @SalespersonWorkerID,
            @ContractFilePath,
            @DiscountPercentage,
            @FinalPrice,
            @PaymentOption,
            @Tax,
            -- Get current date for start
            CAST(GETDATE() AS DATE), 
            -- All subscriptions start as recurring without an end date
            NULL
        );

        -- Get the key from the new row to insert into the HARVAssignment table
        SET @NewSubscriptionID = SCOPE_IDENTITY();

        -- 3. Create the HARVAssignment row
        INSERT INTO HARVAssignment (
            HARVserialNumber, 
            ZonezoneID, 
            ServiceserviceID, 
            SubscriptionInstancesubscriptionID, 
            exclusive
        )
        VALUES (
            @HARVSerialNumber, 
            @ZoneID, 
            @ServiceID, 
            @NewSubscriptionID, 
            1
        );
        
        COMMIT TRANSACTION;
        PRINT 'Transaction A: Standard subscription successfully registered.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        PRINT 'Am error occured during Transaction A.';
        THROW;
    END CATCH
END;
GO

-- B. For each salesperson list the subscribers they have sold a subscription to. The
-- transaction receives the salesperson's name as input, and presents each subscriber's
-- name, address, and the % they were discounted.
CREATE PROCEDURE Transaction_B
    @SalespersonFirstName VARCHAR(50),
    @SalespersonLastName VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Verify that the salesperson exists and holds the correct role
        IF NOT EXISTS (
            SELECT 1 
            FROM Worker w
            INNER JOIN Contact c ON w.ContactcontactID = c.contactID
            WHERE c.firstName = @SalespersonFirstName 
              AND c.lastName = @SalespersonLastName
              AND w.role = 'Salesperson'
        )
        BEGIN
            PRINT 'Salesperson not found or does not have a sales role.';
            RETURN;
        END

        PRINT 'Retrieving subscribers sold by: ' + @SalespersonFirstName + ' ' + @SalespersonLastName;

        -- Query to fetch subscriber details directly using the new column
        SELECT 
            sc.firstName AS [Subscriber First Name],
            sc.lastName AS [Subscriber Last Name],
            sc.address AS [Subscriber Address],
            si.discountPercentage AS [Discount Percentage (%)] -- Dropped the math formulas!
        FROM SubscriptionInstance si
        -- Connect to the Subscriber's profile and Contact details
        INNER JOIN Subscriber s 
            ON si.SubscribersubscriberID = s.subscriberID
        INNER JOIN Contact sc 
            ON s.ContactcontactID = sc.contactID
        -- Connect back to the Salesperson's Contact record via Worker
        INNER JOIN Worker w 
            ON si.WorkerworkerID = w.workerID
        INNER JOIN Contact wc 
            ON w.ContactcontactID = wc.contactID
        WHERE wc.firstName = @SalespersonFirstName
          AND wc.lastName = @SalespersonLastName
          AND w.role = 'Salesperson';

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        PRINT 'An error occurred while executing Transaction B.';
        THROW;
    END CATCH
END;
GO

-- C. Write a query to be used to insert data from a HARV to its stored data on the Coast
-- & Canopy database. The transaction receives the HARV ID and all the data from a
-- data stream. That is made up of one or more records of Temperature,
-- Humidity/Salinity, Ambient light strength, and organic spectral data, time, longitude,
-- latitude, altitude/depth and date time.

-- Create Type for passing in multiple records
DROP TYPE IF EXISTS HARVDataStreamType;
CREATE TYPE HARVDataStreamType AS TABLE (
    [time]          DATETIME NOT NULL,
    longitude       DECIMAL(9, 6) NOT NULL,
    latitude        DECIMAL(8, 6) NOT NULL,
    altitude        DECIMAL(8, 2) NOT NULL,
    temperature     DECIMAL(5, 2) NULL,
    spectral        IMAGE NULL,
    camera          IMAGE NULL,
    light           DECIMAL(8, 2) NULL,
    humidity        DECIMAL(5, 2) NULL,
    turbidity       DECIMAL(5, 2) NULL,
    salinity        BIGINT NULL
);
GO
-- Procedure
CREATE PROCEDURE Transaction_C
    @TargetHARVId INT,
    @DataStream HARVDataStreamType READONLY
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        -- Validate HARV exists
        IF NOT EXISTS (SELECT 1 FROM HARV WHERE serialNumber = @TargetHARVId)
        BEGIN
            RAISERROR('Validation Failed: The specified HARV ID does not exist.', 16, 1);
        END;
        -- Insert all readings passed into the procedure
        INSERT INTO Reading (
            HARVserialNumber, 
            [time], 
            longitude,
            latitude, 
            altitude, 
            temperature, 
            spectral, 
            camera, 
            light, 
            humidity, 
            turbidity, 
            salinity
        )
        SELECT 
            @TargetHARVId, 
            [time], 
            longitude, 
            latitude, 
            altitude, 
            temperature, 
            spectral, 
            camera, 
            light, 
            humidity, 
            turbidity, 
            salinity
        FROM @DataStream;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        PRINT 'An error occurred while executing Transaction C.';
        THROW;
    END CATCH
END;
GO

-- D. For a Platinum subscription list all the data collected. The transaction receives the
-- contracting organisation's name and presents for each collected data record: the
-- contracting organisation's name, a HARV ID, Temperature, Humidity/Salinity, Ambient
-- light strength, and organic spectral data, Latitude, Longitude, Altitude/Depth, Date
-- and time of the data sample.
CREATE PROCEDURE Transaction_D
    @OrganizationName VARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT 
            C.lastName AS Contracting_Organisation_Name,
            R.HARVserialNumber AS HARV_ID,
            R.temperature AS Temperature,
            R.humidity AS Humidity,
            R.salinity AS Salinity,
            R.light AS Ambient_Light_Strength,
            R.spectral AS Organic_Spectral_Data,
            R.latitude AS Latitude,
            R.longitude AS Longitude,
            R.altitude AS Altitude_Depth,
            R.[time] AS Sample_DateTime
        FROM Subscriber SUB
        INNER JOIN Contact C ON SUB.ContactcontactID = C.contactID
        INNER JOIN SubscriptionInstance SI ON SUB.subscriberID = SI.SubscribersubscriberID
        INNER JOIN Subscription S ON SI.Subscriptiontype = S.type
        INNER JOIN HARVAssignment HA ON SI.subscriptionID = HA.SubscriptionInstancesubscriptionID
        INNER JOIN HARV H ON HA.HARVserialNumber = H.serialNumber
        INNER JOIN Reading R ON H.serialNumber = R.HARVserialNumber
        WHERE 
            -- Validate organisation name
            C.lastName = @OrganizationName
        ORDER BY 
            R.[time] DESC;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        PRINT 'An error occurred while executing Transaction C.';
        THROW;
    END CATCH
END;
GO

-- E. For each subscription produce an invoice for the current month. The transaction
-- produces an output from separate queries that lists the Date, Subscriber Name,
-- Address, the subscription level (Standard, Gold, Platinum, or Super Platinum), followed
-- by the list of Zones, services provided in the last month, and the total exclusive of
-- GST, the total inclusive of GST, and the total tax. NOTE: In SQL Server you should use
-- a series of PRINT commands within at least one CURSOR.
CREATE PROCEDURE Transaction_E
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @SubInstanceID  INT;
    DECLARE @SubName        VARCHAR(128);
    DECLARE @Address        VARCHAR(512);
    DECLARE @SubLevel       VARCHAR(256);
    DECLARE @BasePrice      DECIMAL(8,2);
    DECLARE @DiscountPct    DECIMAL(5,2);
    -- Create Cursor
    DECLARE AutoInvoiceCursor CURSOR FAST_FORWARD FOR
        SELECT 
            SI.subscriptionID,
            CONCAT(C.firstName + ' ', C.lastName),
            C.address,
            SI.Subscriptiontype,
            S.basePrice,
            SI.discountPercentage
        FROM SubscriptionInstance SI
        INNER JOIN Subscriber SUB ON SI.SubscribersubscriberID = SUB.subscriberID
        INNER JOIN Contact C ON SUB.ContactcontactID = C.contactID
        INNER JOIN Subscription S ON SI.Subscriptiontype = S.type
        WHERE SI.startDate <= GETDATE() 
          AND (SI.endDate IS NULL OR SI.endDate >= GETDATE());

    BEGIN TRY
        BEGIN TRANSACTION;
        -- Get cursor
        OPEN AutoInvoiceCursor;
        FETCH NEXT FROM AutoInvoiceCursor INTO @SubInstanceID, @SubName, @Address, @SubLevel, @BasePrice, @DiscountPct;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            -- Insert Invoice Record
            INSERT INTO invoice (SubscriptionInstancesubscriptionID, documentFilePath)
            VALUES (@SubInstanceID, '/invoices/' + CAST(@SubInstanceID AS VARCHAR(10)) + '.pdf');

            -- Calculate Financials locally
            DECLARE @Exclusive DECIMAL(10,2) = CAST((@BasePrice * (1.0 - (@DiscountPct / 100.0))) AS DECIMAL(10,2));
            DECLARE @Tax DECIMAL(10,2) = CAST((@Exclusive * 0.15) AS DECIMAL(10,2));
            DECLARE @Inclusive DECIMAL(10,2) = @Exclusive + @Tax;

            -- Build comma-separated strings for Zones and Services to prevent multi-grid spawning
            DECLARE @ZoneList VARCHAR(MAX) = '';
            SELECT @ZoneList = @ZoneList + CAST(ZonezoneID AS VARCHAR(10)) + ', ' 
            FROM HARVAssignment WHERE SubscriptionInstancesubscriptionID = @SubInstanceID;
            IF LEN(@ZoneList) > 0 SET @ZoneList = LEFT(@ZoneList, LEN(@ZoneList) - 1); -- Clean trailing comma

            DECLARE @ServiceList VARCHAR(MAX) = '';
            SELECT DISTINCT @ServiceList = @ServiceList + S.description + ', '
            FROM HARVAssignment HA
            INNER JOIN AssignmentAction AA ON HA.AssignmentID = AA.HARVAssignmentAssignmentID
            INNER JOIN Service S ON HA.ServiceserviceID = S.serviceID
            WHERE HA.SubscriptionInstancesubscriptionID = @SubInstanceID AND AA.[Time] >= DATEADD(month, -1, GETDATE());
            IF LEN(@ServiceList) > 0 SET @ServiceList = LEFT(@ServiceList, LEN(@ServiceList) - 1);

            -- Clean Text Report
            PRINT '==================================================';
            PRINT 'INVOICE DATE: ' + CONVERT(VARCHAR(10), GETDATE(), 120);
            PRINT 'SUBSCRIBER:   ' + @SubName;
            PRINT 'ADDRESS:      ' + @Address;
            PRINT 'TIER LEVEL:   ' + @SubLevel;
            PRINT 'ZONES:        ' + ISNULL(@ZoneList, 'None');
            PRINT 'SERVICES:     ' + ISNULL(@ServiceList, 'None');
            PRINT '--------------------------------------------------';
            PRINT 'EXCLUSIVE TOTAL: $' + CAST(@Exclusive AS VARCHAR(15));
            PRINT 'TAX TOTAL (GST): $' + CAST(@Tax AS VARCHAR(15));
            PRINT 'INCLUSIVE TOTAL: $' + CAST(@Inclusive AS VARCHAR(15));
            PRINT '==================================================' + CHAR(13);

            FETCH NEXT FROM AutoInvoiceCursor INTO @SubInstanceID, @SubName, @Address, @SubLevel, @BasePrice, @DiscountPct;
        END;

        CLOSE AutoInvoiceCursor;
        DEALLOCATE AutoInvoiceCursor;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('global', 'AutoInvoiceCursor') >= 0
        BEGIN
            CLOSE AutoInvoiceCursor;
            DEALLOCATE AutoInvoiceCursor;
        END
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- F. For a given HARV list all the suppliers of parts and the last time they were
-- maintained. The transaction receives the HARV ID, and presents the Supplier Name,
-- Part Name, Last Maintenance.
CREATE PROCEDURE Transaction_F
    @TargetHARVId INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Ensure the requested HARV exists
        IF NOT EXISTS (SELECT 1 FROM HARV WHERE serialNumber = @TargetHARVId)
        BEGIN
            RAISERROR('Validation Error: The specified HARV ID does not exist.', 16, 1);
            RETURN;
        END;

        -- Supplier Name, Part Name, and Last Maintenance
        SELECT 
            SPL.name AS [Supplier Name],
            P.type AS [Part Name],
            -- Find the latest maintenance timestamp for this specific HARV
            (
                SELECT MAX([time]) 
                FROM HARVMaintenance 
                WHERE HARVserialNumber = @TargetHARVId
            ) AS [Last Maintenance]
        FROM Part P
        -- Join to PartInstallation to verify the part was actually put on this HARV
        INNER JOIN PartInstallation PI ON P.serialNumber = PI.PartserialNumber
        -- Join to Supplier to get the manufacturing company name
        INNER JOIN Supplier SPL ON P.SuppliersupplierID = SPL.supplierID
        WHERE 
            PI.HARVserialNumber = @TargetHARVId;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        PRINT 'An error occurred while executing Transaction C.';
        THROW;
    END CATCH;
END;
GO

-- G. Find the locations and Zones that a HARV is contracted to, that have not been
-- visited to service in the last 5 days. The transaction receives the HARV ID. The
-- transaction lists the HARV ID, Contracting Organisation's Name, Zone, and Service
-- that has not been undertaken.
CREATE PROCEDURE Transaction_G
    @TargetHARVId INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Validate HARV exists
        IF NOT EXISTS (SELECT 1 FROM HARV WHERE serialNumber = @TargetHARVId)
        BEGIN
            RAISERROR('Validation Error: The specified HARV ID does not exist.', 16, 1);
            RETURN;
        END;

        -- Find unvisited contract allocations
        SELECT 
            HA.HARVserialNumber AS HARV_ID,
            CONCAT(C.firstName + ' ', C.lastName) AS Contracting_Organisation_Name,
            HA.ZonezoneID AS Zone_ID,
            S.description AS Unexecuted_Service
        FROM HARVAssignment HA
        INNER JOIN SubscriptionInstance SI ON HA.SubscriptionInstancesubscriptionID = SI.subscriptionID
        INNER JOIN Subscriber SUB ON SI.SubscribersubscriberID = SUB.subscriberID
        INNER JOIN Contact C ON SUB.ContactcontactID = C.contactID
        INNER JOIN Service S ON HA.ServiceserviceID = S.serviceID
        WHERE 
            HA.HARVserialNumber = @TargetHARVId
            -- Filter out assignments that HAVE been visited in the last 5 days
            AND NOT EXISTS (
                SELECT 1 
                FROM AssignmentAction AA
                WHERE AA.HARVAssignmentAssignmentID = HA.AssignmentID
                  AND AA.[Time] >= DATEADD(day, -5, GETDATE())
            );

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        PRINT 'An error occurred while executing Transaction C.';
        THROW;
    END CATCH;
END;
GO

-- H. Delete the data collected for a given Contract. The transaction receives a Contract
-- ID; the data collected for a Contract is deleted.
CREATE PROCEDURE Transaction_H
    @TargetContractId INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Ensure the Contract exists
        IF NOT EXISTS (SELECT 1 FROM SubscriptionInstance WHERE subscriptionID = @TargetContractId)
        BEGIN
            RAISERROR('Validation Error: The specified Contract ID does not exist.', 16, 1);
            RETURN;
        END;

        BEGIN TRANSACTION;

        -- Delete Readings collected under this contract
        DELETE R
        FROM Reading R
        INNER JOIN HARVAssignment HA ON R.HARVserialNumber = HA.HARVserialNumber
        WHERE HA.SubscriptionInstancesubscriptionID = @TargetContractId;

        -- Delete Service Actions logged under this contract
        DELETE AA
        FROM AssignmentAction AA
        INNER JOIN HARVAssignment HA ON AA.HARVAssignmentAssignmentID = HA.AssignmentID
        WHERE HA.SubscriptionInstancesubscriptionID = @TargetContractId;

        -- Delete HARV Assignments
        DELETE FROM HARVAssignment
        WHERE SubscriptionInstancesubscriptionID = @TargetContractId;

        COMMIT TRANSACTION;
        PRINT 'Transaction Successful: All data collected for Contract ID ' + CAST(@TargetContractId AS VARCHAR(10)) + ' has been deleted.';

    END TRY
    BEGIN CATCH
        -- Rollback if anything fails mid-deletion
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- I. Write a query that displays the total cost of all parts replaced in maintenance of a
-- HARV in the last ten years. The transaction displays the HARV ID, the name of the
-- Engineer who built the HARV, the beginning date, end date and Total Cost of replaced
-- parts, for every HARV.
CREATE PROCEDURE Transaction_I
    @TargetHARVId INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Current Date
        DECLARE @EndDate DATETIME = GETDATE();
        -- 10 Years ago
        DECLARE @StartDate DATETIME = DATEADD(year, -10, GETDATE());

        SELECT 
            H.serialNumber AS HARV_ID,
            CONCAT(C.firstName + ' ', C.lastName)   AS [Builder Engineer Name],
            CONVERT(VARCHAR(10), @StartDate, 120)   AS [Beginning Date],
            CONVERT(VARCHAR(10), @EndDate, 120)     AS [End Date],
            -- $0.00 if a HARV hasn't needed parts yet
            ISNULL(SUM(P.cost), 0.00)               AS [Total Cost]
        FROM HARV H
        -- Join build tracking records to get assembly data
        INNER JOIN HARVBuild HB ON H.serialNumber = HB.HARVserialNumber
        INNER JOIN Worker W     ON HB.WorkerworkerID = W.workerID
        INNER JOIN Contact C    ON W.ContactcontactID = C.contactID
        -- LEFT JOIN ensures a HARV with 0 part replacements still appears in the output
        LEFT JOIN Part P        ON H.serialNumber = P.HARVserialNumber 
            AND P.purchaseDate BETWEEN @StartDate AND @EndDate
        WHERE
            H.SerialNumber = @TargetHARVId
        GROUP BY 
            H.serialNumber, 
            C.firstName, 
            C.lastName;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- J. Log a completed 5-year scheduled maintenance task for a HARV in the field. The
-- transaction receives the HARV ID, the Third-Party Maintainer ID, the Part ID, the
-- Supplier ID, and the current Date. The transaction updates the last maintenance date
-- for that specific HARV's part and records the specific purchase cost of the
-- replacement part from that chosen supplier.
CREATE PROCEDURE sp_LogHARVMaintenance
    @HARVserialNumber INT,
    @WorkerID         INT,
    @PartSerialNumber BIGINT,
    @SupplierID       INT,
    @CurrentDate      DATETIME,
    @MaintenanceDesc  VARCHAR(2048) = '5-year scheduled maintenance'
AS
BEGIN
    SET NOCOUNT ON;

    -- Local variable to hold the fetched cost
    DECLARE @PartCost DECIMAL(10, 2);

    -- Start the explicit transaction
    BEGIN TRANSACTION;

    BEGIN TRY
        
        -- Fetch the part cost and verify that the part exists and belongs to the supplier
        SELECT @PartCost = cost 
        FROM Part 
        WHERE serialNumber = @PartSerialNumber 
          AND SuppliersupplierID = @SupplierID;

        -- Validate part exists
        IF @PartCost IS NULL
        BEGIN
            RAISERROR('Validation Error: Part not found.', 16, 1);
        END

        -- Record the overall HARV maintenance task
        INSERT INTO HARVMaintenance (
            HARVserialNumber, 
            [time], 
            WorkerworkerID, 
            description
        )
        VALUES (
            @HARVserialNumber, 
            @CurrentDate, 
            @WorkerID, 
            @MaintenanceDesc
        );

        -- Update the Part record to link it to the specific HARV asset
        UPDATE Part
        SET 
            HARVserialNumber = @HARVserialNumber
        WHERE 
            serialNumber = @PartSerialNumber;

        -- Record the specific installation/replacement mapping
        INSERT INTO PartInstallation (
            WorkerworkerID, 
            PartserialNumber, 
            HARVserialNumber, 
            installTime
        )
        VALUES (
            @WorkerID, 
            @PartSerialNumber, 
            @HARVserialNumber, 
            @CurrentDate
        );

        -- Commit the transaction safely
        COMMIT TRANSACTION;
        PRINT 'Maintenance successfully logged.';

    END TRY
    BEGIN CATCH
        -- Rollback changes if anything fails
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- Initialisation

EXEC InitialiseDatabase;
GO
EXEC PopulateDatabase;
GO

-- EXECUTE Transactions

-- Transaction_A
EXEC Transaction_A 
    @SalespersonWorkerID = 1,                         -- Alex Green (Salesperson)
    @SubscriberID = 3,                                -- Jessica Harrison
    @HARVSerialNumber = 4,                            -- QuadCopter-Surveying
    @ZoneID = 3,                                      -- Central Otago Sector
    @ServiceID = 1,                                   -- Crop Surveillance
    @DiscountPercentage = 10.00,                      -- 10% promotional discount
    @ContractFilePath = '/contracts/c_std_new.pdf',   -- Standard path formatting
    @PaymentOption = 1,                               -- 1 for Automatic Direct Debit
    @Tax = 20.25;                                     -- Standard calculation layout
GO
-- Check Transaction A
SELECT 
    si.subscriptionID AS [Subscription ID],
    si.Subscriptiontype AS [Plan Type],
    c.firstName + ' ' + c.lastName AS [Subscriber Name],
    w.WorkerID AS [Salesperson ID],
    si.price AS [Final Price (After Discount)],
    si.tax AS [Tax Charged],
    si.startDate AS [Start Date],
    ha.HARVserialNumber AS [Assigned HARV #],
    s.description AS [Service Type],
    ha.ZonezoneID AS [Monitored Zone ID]
FROM SubscriptionInstance si
INNER JOIN HARVAssignment ha 
    ON si.subscriptionID = ha.SubscriptionInstancesubscriptionID
INNER JOIN Subscriber sub 
    ON si.SubscribersubscriberID = sub.subscriberID
INNER JOIN Contact c 
    ON sub.ContactcontactID = c.contactID
INNER JOIN Worker w 
    ON si.WorkerworkerID = w.workerID
INNER JOIN Service s 
    ON ha.ServiceserviceID = s.serviceID
WHERE si.SubscribersubscriberID = 3
ORDER BY si.subscriptionID DESC;
GO

-- Transaction B
EXEC Transaction_B
    @SalespersonFirstName = Jordan,
    @SalespersonLastName = Taylor;
GO

-- Transaction C
-- Create Datastream to pass into exec
DECLARE @HARVDataStream HARVDataStreamType;
INSERT INTO @HARVDataStream (
    [time],
    longitude,
    latitude,
    altitude,
    temperature,
    spectral,
    camera,
    light,
    humidity,
    turbidity,
    salinity
)
VALUES
(
    '2026-06-24 14:30:00',  
    106.827100,             
    -6.175100,              
    15.50,                  
    24.50,                  
    NULL,                   
    NULL,                   
    450.20,                 
    65.20,                  
    1.20,                   
    0
),
(
    '2026-06-24 14:35:00',  
    106.827300,             
    -6.175300,              
    15.60,                  
    24.70,                  
    NULL,                   
    NULL,                   
    448.10,                 
    65.40,                  
    1.15,                   
    0                       
);
-- Execute procedure
EXEC Transaction_C    
    @TargetHARVId = 3,
    @DataStream = @HARVDataStream;
-- Check Data
SELECT * FROM Reading
WHERE HARVserialNumber = 3
ORDER BY [time] DESC;
GO

-- Transaction D
EXEC Transaction_D @OrganizationName = 'Hill';
GO

-- Transaction E
Exec Transaction_E;
GO

-- Transaction F
EXEC Transaction_F @TargetHARVId = 1;
GO

-- Transaction G
EXEC Transaction_G @TargetHARVId = 1;
GO

-- Transaction H
-- Before
SELECT 'HARVAssignment Rows' AS Before, COUNT(*) AS [Row Count] 
FROM HARVAssignment WHERE SubscriptionInstancesubscriptionID = 1;
-- Deletion
EXEC Transaction_H @TargetContractId = 1;
-- After
SELECT 'HARVAssignment Rows' AS After, COUNT(*) AS [Row Count] 
FROM HARVAssignment WHERE SubscriptionInstancesubscriptionID = 1;
GO

-- Transaction I
EXEC Transaction_I @TargetHARVId = 3;
GO

-- Transaction J
-- Get current date
DECLARE @Today DATETIME = GETDATE();
-- execute procedure
EXEC sp_LogHARVMaintenance 
    @HARVserialNumber = 1,
    @WorkerID         = 7,
    @PartSerialNumber = 1,
    @SupplierID       = 1,
    @CurrentDate      = @Today,
    @MaintenanceDesc  = 'Scheduled 5-year maintenance check and part replacement.';
-- check data
SELECT 
    m.HARVserialNumber AS [HARV ID],
    p.[type] AS [Part Swapped],
    p.cost AS [Part Cost],
    s.[name] AS Supplier,
    c.firstName + ' ' + c.lastName AS [Maintainer Name],
    m.[time] AS [Log Date],
    m.[description] AS Details
FROM HARVMaintenance m
INNER JOIN PartInstallation pi 
    ON m.HARVserialNumber = pi.HARVserialNumber 
   AND m.WorkerworkerID = pi.WorkerworkerID 
   AND m.[time] = pi.installTime
INNER JOIN Part p 
    ON pi.PartserialNumber = p.serialNumber
INNER JOIN Supplier s 
    ON p.SuppliersupplierID = s.supplierID
INNER JOIN Worker w 
    ON m.WorkerworkerID = w.workerID
INNER JOIN Contact c 
    ON w.ContactcontactID = c.contactID
WHERE m.HARVserialNumber = 1 
  AND p.serialNumber = 1
ORDER BY m.[time] DESC;
GO
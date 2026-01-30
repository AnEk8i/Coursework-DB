CREATE DATABASE archive;

USE archive;

CREATE TABLE Shelves (
	ID_Shelf INT PRIMARY KEY AUTO_INCREMENT,
    Shelf_Number INT NOT NULL UNIQUE
) AUTO_INCREMENT = 50000;

CREATE TABLE Shelf_Sections (
	ID_Section INT PRIMARY KEY AUTO_INCREMENT,
    Section_Number INT NOT NULL,
    ID_Shelf INT NOT NULL,
    CONSTRAINT FK_Shelf_Sections FOREIGN KEY (ID_Shelf) REFERENCES Shelves(ID_Shelf) ON DELETE CASCADE
) AUTO_INCREMENT = 60000;

CREATE TABLE Shelf_Cells (
	ID_Cell INT PRIMARY KEY AUTO_INCREMENT,
    Cell_Number INT NOT NULL,
    ID_Section INT NOT NULL,
    CONSTRAINT FK_Section_Cells FOREIGN KEY (ID_Section) REFERENCES Shelf_Sections(ID_Section) ON DELETE CASCADE
) AUTO_INCREMENT = 70000;

CREATE TABLE Documents (
	ID_Document INT PRIMARY KEY AUTO_INCREMENT,
    Document_Name VARCHAR(50) NOT NULL,
    Inventory_Number VARCHAR(50) NOT NULL UNIQUE,
    ID_Cell INT NOT NULL,
    Theme VARCHAR(50) NOT NULL,
    Arrive_Date DATE DEFAULT (CURDATE()),
    Copies_Number INT DEFAULT 1,
    Document_Status ENUM('В архіві', 'Взятий', 'Втрачений') DEFAULT 'В архіві',
    CONSTRAINT FK_Document_Cell FOREIGN KEY (ID_Cell) REFERENCES Shelf_Cells(ID_Cell) ON UPDATE CASCADE
) AUTO_INCREMENT = 10000;
    
CREATE TABLE Couples (
	ID_Couple INT PRIMARY KEY AUTO_INCREMENT,
	ID_Document INT NOT NULL,
    ID_Copy INT NOT NULL,
    UNIQUE (ID_Document, ID_Copy),
    CONSTRAINT FK_Original_Document FOREIGN KEY (ID_Document) REFERENCES Documents(ID_Document) ON DELETE CASCADE,
    CONSTRAINT FK_Copy_Document FOREIGN KEY (ID_Copy) REFERENCES Documents(ID_Document) ON DELETE CASCADE
) AUTO_INCREMENT = 20000;

CREATE TABLE Employees (
    ID_Employee INT PRIMARY KEY AUTO_INCREMENT,
    Employee_Number VARCHAR(50) NOT NULL UNIQUE,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Middle_Name VARCHAR(50),
    Phone_Number VARCHAR(20) NOT NULL,
    Hire_Date DATE DEFAULT (CURDATE())
) AUTO_INCREMENT = 30000;

CREATE TABLE Departments (
    ID_Department INT PRIMARY KEY AUTO_INCREMENT,
    Department_Name VARCHAR(100) NOT NULL UNIQUE,
    Phone_Number VARCHAR(20) NOT NULL
) AUTO_INCREMENT = 80000;

CREATE TABLE Abonents (
    ID_Abonent INT PRIMARY KEY AUTO_INCREMENT,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50) NOT NULL,
    Middle_Name VARCHAR(50),
    Department_ID INT NOT NULL,
    Phone_Number VARCHAR(20),
    Permissions ENUM('Дозвіл є', 'Дозволу немає') DEFAULT 'Дозвіл є',
    CONSTRAINT FK_Abonent_Department FOREIGN KEY (Department_ID) REFERENCES Departments(ID_Department) ON DELETE CASCADE
) AUTO_INCREMENT = 40000;

CREATE TABLE Operations (
    ID_Operation INT PRIMARY KEY AUTO_INCREMENT,
    ID_Document INT NOT NULL,
    Operation_Type ENUM('Видано', 'Повернено', 'Втрата', 'Додано') NOT NULL DEFAULT 'Додано',
    Operation_Date DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT FK_Operation_Document FOREIGN KEY (ID_Document) REFERENCES Documents(ID_Document) ON DELETE CASCADE
) AUTO_INCREMENT = 90000;

CREATE TABLE Archive (
    ID_Record INT PRIMARY KEY AUTO_INCREMENT,
    ID_Operation INT NOT NULL,
    ID_Document INT NOT NULL,
    ID_Employee INT,
    ID_Abonent INT,
    Operation_Type ENUM('Видано', 'Повернено', 'Втрата', 'Додано') NOT NULL,
    Record_Date DATETIME DEFAULT CURRENT_TIMESTAMP,
    Last_Updated DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT FK_Archive_Operation FOREIGN KEY (ID_Operation) REFERENCES Operations(ID_Operation) ON DELETE CASCADE,
    CONSTRAINT FK_Archive_Document FOREIGN KEY (ID_Document) REFERENCES Documents(ID_Document) ON DELETE CASCADE,
    CONSTRAINT FK_Archive_Employee FOREIGN KEY (ID_Employee) REFERENCES Employees(ID_Employee) ON DELETE SET NULL,
    CONSTRAINT FK_Archive_Abonent FOREIGN KEY (ID_Abonent) REFERENCES Abonents(ID_Abonent) ON DELETE SET NULL
);

CREATE TABLE Storage_Status (
    ID_Status INT PRIMARY KEY AUTO_INCREMENT,
    ID_Shelf INT NOT NULL,
    ID_Section INT,
    ID_Cell INT,
    Shelf_Place ENUM('Вільне', 'Зайняте') DEFAULT 'Вільне',
    Section_Place ENUM('Вільне', 'Зайняте') DEFAULT 'Вільне',
    Cell_Place ENUM('Вільне', 'Зайняте') DEFAULT 'Вільне',
    Last_Updated DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT FK_Storage_Shelf FOREIGN KEY (ID_Shelf) REFERENCES Shelves(ID_Shelf) ON DELETE CASCADE,
    CONSTRAINT FK_Storage_Section FOREIGN KEY (ID_Section) REFERENCES Shelf_Sections(ID_Section) ON DELETE CASCADE,
    CONSTRAINT FK_Storage_Cell FOREIGN KEY (ID_Cell) REFERENCES Shelf_Cells(ID_Cell) ON DELETE CASCADE
) AUTO_INCREMENT = 100000;

CREATE TABLE Archive_Capacity(
    ID_Capacity INT PRIMARY KEY AUTO_INCREMENT,
    Total_Shelves INT NOT NULL,
    Total_Sections INT NOT NULL,
    Total_Cells INT NOT NULL,
    Last_Updated DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
        
DELIMITER //

CREATE PROCEDURE GetMostRequestedDocument()
BEGIN
    SELECT DC.Document_Name AS 'Документ', 
        COUNT(AR.ID_Operation) AS `Кількість запитів`
    FROM Documents AS DC
    JOIN Archive AS AR 
    ON DC.ID_Document = AR.ID_Document
    WHERE AR.Operation_Type = 'Видано'
    GROUP BY DC.Document_Name
    ORDER BY `Кількість запитів` DESC
    LIMIT 1;
END //

CREATE PROCEDURE GetDocumentThemeCount(IN Name_Theme VARCHAR(50))
BEGIN
    SELECT Theme AS 'Тема', 
        SUM(Copies_Number) AS 'Загальна Кількість'
    FROM Documents
    WHERE Theme = Name_Theme
    GROUP BY Theme;
END //

CREATE PROCEDURE GetDocumentThemeName(IN Name_Document VARCHAR(50))
BEGIN
	SELECT Document_Name AS 'Назва', Theme AS 'Тема'
    FROM Documents
    WHERE Name_Document = Document_Name;
END//

CREATE PROCEDURE GetDocumentMaxCopies()
BEGIN
    SELECT Document_Name AS 'Назва', 
        MAX(Copies_Number) AS `Кількість копій`
    FROM Documents
    GROUP BY Document_Name
    ORDER BY `Кількість копій` DESC
    LIMIT 1;
END //

CREATE PROCEDURE GetLastAbonentByDocument(IN Document_Id INT)
BEGIN
    SELECT AB.Last_Name, AB.First_Name, AB.Middle_Name, 
		Document_Id, AR.Operation_Type, AR.Record_Date
    FROM Abonents AS AB
    JOIN Archive AS AR 
	ON AB.ID_Abonent = AR.ID_Abonent
	WHERE AR.ID_Document = Document_Id
	ORDER BY AR.Record_Date DESC
    LIMIT 1;
END //

CREATE PROCEDURE GetArchiveStatus()
BEGIN
	SELECT 
        (SELECT COUNT(DISTINCT ID_Shelf) 
         FROM Storage_Status 
         WHERE Shelf_Place = 'Вільне') AS 'Стелажі',
        (SELECT COUNT(DISTINCT ID_Section) 
         FROM Storage_Status 
         WHERE Section_Place = 'Вільне') AS 'Секції',
        (SELECT COUNT(ID_Cell) 
         FROM Storage_Status 
         WHERE Cell_Place = 'Вільне') AS 'Комірки';
END//

CREATE PROCEDURE GetUnusedDocuments()
BEGIN
    SELECT DISTINCT DC.ID_Document, DC.Document_Name, DC.Inventory_Number, 
		DC.Theme, MAX(AR.Record_Date) AS Last_Used
    FROM Documents AS DC
    LEFT JOIN Archive AS AR 
    ON DC.ID_Document = AR.ID_Document
    JOIN Shelf_Cells AS SC 
    ON DC.ID_Cell = SC.ID_Cell
    JOIN Shelf_Sections AS SS 
    ON SC.ID_Section = SS.ID_Section
    JOIN Shelves AS SH 
    ON SS.ID_Shelf = SH.ID_Shelf
    WHERE AR.Operation_Type IN ('Видано','Повернено')
    GROUP BY DC.ID_Document, DC.Document_Name, DC.Inventory_Number, 
		DC.Theme
    HAVING Last_Used < DATE_SUB(CURDATE(), INTERVAL 5 YEAR)
	OR Last_Used IS NULL
    ORDER BY Last_Used;
END //

CREATE PROCEDURE GetDepartmentAbonents(IN Name_Department VARCHAR(50))
BEGIN
    SELECT AB.First_Name, AB.Last_Name, AB.Middle_Name, AB.Phone_Number, 
		DP.Department_Name, AB.Permissions,
        COUNT(AR.ID_Operation) AS Total_Operations
    FROM Abonents AS AB
    JOIN Departments AS DP 
    ON AB.Department_ID = DP.ID_Department
    LEFT JOIN Archive AS AR 
    ON AB.ID_Abonent = AR.ID_Abonent
    WHERE DP.Department_Name = Name_Department
    GROUP BY AB.ID_Abonent
    ORDER BY AB.Last_Name, AB.First_Name;
END //

CREATE PROCEDURE GetArchiveReport()
BEGIN
    SELECT DC.Theme, DC.Document_Name, DC.Copies_Number,
        CONCAT('Стелаж ', SH.Shelf_Number, ', Секція ', SS.Section_Number, ', Комірка ', SC.Cell_Number) AS Storage_Location
    FROM Documents AS DC
    JOIN Shelf_Cells AS SC 
    ON DC.ID_Cell = SC.ID_Cell
    JOIN Shelf_Sections AS SS 
    ON SC.ID_Section = SS.ID_Section
    JOIN Shelves AS SH 
    ON SS.ID_Shelf = SH.ID_Shelf
    WHERE DC.Document_Status = 'В архіві'
    ORDER BY DC.Theme, DC.Document_Name;

    SELECT COUNT(*) AS Total_Documents,
           SUM(Copies_Number) AS Total_Copies
    FROM Documents
    WHERE Document_Status = 'В архіві';
    
    SELECT DC.ID_Document, DC.Document_Name, DC.Copies_Number, 
    DC.Arrive_Date
    FROM Documents AS DC
    WHERE DC.Arrive_Date >= DATE_SUB(CURDATE(), INTERVAL 1 MONTH)
    ORDER BY DC.Arrive_Date DESC;

END //

DELIMITER ;

DELIMITER //

CREATE TRIGGER UpdateDocumentStatusInsert
AFTER INSERT ON Archive
FOR EACH ROW
BEGIN
    IF NEW.Operation_Type = 'Видано' THEN
        UPDATE Documents
        SET Document_Status = 'Взятий'
        WHERE ID_Document = NEW.ID_Document;
    ELSEIF NEW.Operation_Type = 'Повернено' THEN
        UPDATE Documents
        SET Document_Status = 'В архіві'
        WHERE ID_Document = NEW.ID_Document;
    ELSEIF NEW.Operation_Type = 'Втрата' THEN
        UPDATE Documents
        SET Document_Status = 'Втрачений'
        WHERE ID_Document = NEW.ID_Document;
    END IF;
END//

CREATE TRIGGER UpdateDocumentStatusUpdate
AFTER UPDATE ON Archive
FOR EACH ROW
BEGIN
    IF NEW.Operation_Type = 'Видано' THEN
        UPDATE Documents
        SET Document_Status = 'Взятий'
        WHERE ID_Document = NEW.ID_Document;
    ELSEIF NEW.Operation_Type = 'Повернено' THEN
        UPDATE Documents
        SET Document_Status = 'В архіві'
        WHERE ID_Document = NEW.ID_Document;
    ELSEIF NEW.Operation_Type = 'Втрата' THEN
        UPDATE Documents
        SET Document_Status = 'Втрачений'
        WHERE ID_Document = NEW.ID_Document;
    END IF;
END//

CREATE TRIGGER UpdateStorageStatusInsert
AFTER INSERT ON Documents
FOR EACH ROW
BEGIN
    DECLARE Section_Id INT;
    DECLARE Shelf_Id INT;
    
    SELECT ID_Section INTO Section_Id 
    FROM Shelf_Cells 
    WHERE ID_Cell = NEW.ID_Cell;
    
    SELECT ID_Shelf INTO Shelf_Id 
    FROM Shelf_Sections 
    WHERE ID_Section = Section_Id;
    
    UPDATE Storage_Status 
    SET Cell_Place = 'Зайняте',
        Section_Place = 'Зайняте',
        Shelf_Place = 'Зайняте'
    WHERE ID_Cell = NEW.ID_Cell 
    AND ID_Section = Section_Id 
    AND ID_Shelf = Shelf_Id;
END//

CREATE TRIGGER UpdateStorageStatusUpdate
AFTER UPDATE ON Documents
FOR EACH ROW
BEGIN
    DECLARE Section_Id INT;
    DECLARE Shelf_Id INT;
    
    SELECT ID_Section INTO Section_Id 
    FROM Shelf_Cells 
    WHERE ID_Cell = NEW.ID_Cell;
    
    SELECT ID_Shelf INTO Shelf_Id 
    FROM Shelf_Sections 
    WHERE ID_Section = Section_Id;
    
    UPDATE Storage_Status 
    SET Cell_Place = 'Зайняте', 
		Section_Place = 'Зайняте',
        Shelf_Place = 'Зайняте'
    WHERE ID_Cell = NEW.ID_Cell 
    AND ID_Section = Section_Id 
    AND ID_Shelf = Shelf_Id;
END//

DELIMITER ;

INSERT INTO Shelves (Shelf_Number)
VALUES  (1), 
		(2), 
        (3), 
        (4);

INSERT INTO Shelf_Sections (Section_Number, ID_Shelf)
VALUES  (1, 50000), 
		(2, 50000), 
        (3, 50000), 
        (4, 50000), 
        (5, 50001),
		(6, 50001), 
        (7, 50001), 
        (8, 50001), 
        (9, 50002), 
        (10, 50002),
		(11, 50002), 
        (12, 50002),
        (13, 50003),
        (14, 50003),
        (15, 50003),
        (16, 50003);

INSERT INTO Shelf_Cells (Cell_Number, ID_Section)
VALUES	(1, 60000), 
		(2, 60000), 
        (3, 60001), 
        (4, 60001), 
        (5, 60002),
		(6, 60002), 
        (7, 60003), 
        (8, 60003), 
        (9, 60004), 
        (10, 60004),
		(11, 60005), 
        (12, 60005), 
        (13, 60006), 
        (14, 60006), 
        (15, 60007),
		(16, 60007), 
        (17, 60008), 
        (18, 60008), 
        (19, 60009), 
        (20, 60009),
		(21, 60010), 
        (22, 60010), 
        (23, 60011), 
        (24, 60011),
        (25, 60012),
        (26, 60012),
        (27, 60013),
        (28, 60013),
        (29, 60014),
        (30, 60014),
        (31, 60015),
        (32, 60015);

INSERT INTO Storage_Status (ID_Shelf, ID_Section, ID_Cell)
VALUES 	
		(50000, 60000, 70000),
        (50000, 60000, 70001),
        (50000, 60001, 70002),
        (50000, 60001, 70003),
        (50000, 60002, 70004),
        (50000, 60002, 70005),
        (50000, 60003, 70006),
        (50000, 60003, 70007),
        (50001, 60004, 70008),
        (50001, 60004, 70009),
        (50001, 60005, 70010),
        (50001, 60005, 70011),
        (50001, 60006, 70012),
        (50001, 60006, 70013),
        (50001, 60007, 70014),
        (50001, 60007, 70015),
        (50002, 60008, 70016),
        (50002, 60008, 70017),
        (50002, 60009, 70018),
        (50002, 60009, 70019),
        (50002, 60010, 70020),
        (50002, 60010, 70021),
        (50002, 60011, 70022),
        (50002, 60011, 70023),
        (50003, 60012, 70024),
        (50003, 60012, 70025),
        (50003, 60013, 70026),
        (50003, 60013, 70027),
        (50003, 60014, 70028),
        (50003, 60014, 70029),
        (50003, 60015, 70030),
        (50003, 60015, 70031);
	
INSERT INTO Archive_Capacity (Total_Shelves, Total_Sections, Total_Cells)
VALUES  (3, 12, 24),
		(4, 16, 32);

INSERT INTO Documents (Document_Name, Inventory_Number, ID_Cell, Theme, Arrive_Date, Copies_Number)
VALUES	('Finance_Report_2024', 'FIN-001', 70000, 'Financial Analysis', '2024-12-25', 3),
		('HR_Policy_2024', 'HR-002', 70001, 'Employee Policies', '2024-12-25', 1),
		('Marketing_Strategy_Q1', 'MKT-003', 70002, 'Q1 Strategy', '2024-12-25', 1),
		('IT_Security_Guidelines', 'IT-004', 70003, 'System Security', '2024-12-25', 1),
		('Legal_Contract_Template', 'LEG-005', 70004, 'Contracts', '2024-12-25', 2),
		('Sales_Report_September', 'SAL-006', 70005, 'Monthly Sales', '2024-12-26', 1),
		('Procurement_Policy_2024', 'PRC-007', 70006, 'Purchase Guidelines', '2024-12-26', 1),
		('Customer_Feedback_2023', 'CST-008', 70007, 'Feedback Analysis', '2024-12-26', 1),
		('Finance_Report_2024', 'FIN-009', 70008, 'Financial Analysis', '2024-12-27', 1),
		('Finance_Report_2024', 'FIN-010', 70009, 'Financial Analysis', '2024-12-27', 1),
		('Budget_Plan_2025', 'FIN-011', 70010, 'Budget Allocation', '2024-12-27', 1),
		('Employee_Training_Material', 'HR-012', 70011, 'Training', '2024-12-27', 4),
		('Employee_Training_Material', 'HR-013', 70012, 'Training', '2024-12-28', 1),
		('Data_Backup_Policy', 'IT-014', 70013, 'Data Management', '2024-12-28', 4),
		('Legal_Contract_Template', 'LEG-015', 70014, 'Contracts', '2024-12-29', 1),
		('Employee_Training_Material', 'HR-016', 70015, 'Training', '2024-12-29', 1),
		('Data_Backup_Policy', 'IT-017', 70016, 'Data Management', '2024-12-29', 1),
		('Data_Backup_Policy', 'IT-018', 70017, 'Data Management', '2024-12-31', 1),
		('Prototype_Designs_2024', 'ENG-019', 70018, 'Product Prototypes', '2024-12-31', 1),
		('Employee_Training_Material', 'HR-020', 70019, 'Training', '2024-12-31', 2),
		('Data_Backup_Policy', 'IT-021', 70020, 'Data Management', '2024-12-31', 1),
		('Employee_Training_Material', 'HR-022', 70021, 'Training', '2024-12-31', 1),
		('Digital_Ad_Campaign_2024', 'MKT-023', 70022, 'Campaign Analysis', '2024-01-02', 1),
		('System_Migration_Guide', 'IT-024', 70023, 'Infrastructure Migration', '2024-01-02', 1);
        

INSERT INTO Couples (ID_Document, ID_Copy)
VALUES  (10000, 10008),
		(10000, 10009),
        (10004, 10014),
        (10011, 10012),
        (10011, 10015),
        (10011, 10019),
        (10019, 10021),
        (10013, 10016),
        (10013, 10017),
        (10013, 10020);

INSERT INTO Employees (Employee_Number, First_Name, Last_Name, Middle_Name, Phone_Number)
VALUES	('EMP001', 'Ivan', 'Shevchenko', '', '+3804567890'),
		('EMP002', 'Olena', 'Koval', 'Yanivna', '+3804567891'),
		('EMP003', 'Polina', 'Tkachenko', 'Polinivna', '+3804567892'),
		('EMP004', 'Petro', 'Bondarenko', 'Petrovych', '+3804567893'),
		('EMP005', 'Maria', 'Kruta', 'Maryivna', '+3804567894'),
		('EMP006', 'Lorea', 'Pervana', '', '+3804567895'),
		('EMP007', 'Andrii', 'Pavlenko', 'Andriovych', '+3804507832');

INSERT INTO Departments (Department_Name, Phone_Number)
VALUES	('HR', '+123450001'),
		('IT', '+123450002'),
		('Marketing', '+123450003'),
		('Finance', '+123450004'),
		('Sales', '+123450005'),
		('Support', '+123450006'),
		('Logistics', '+123450007'),
        ('Legal', '123450008');

INSERT INTO Abonents (First_Name, Last_Name, Middle_Name, Department_ID, Phone_Number)
VALUES	('Mariya', 'Hryhorenko', 'Vasylyvna', 80000, '+380450201'),
		('Roman', 'Pylypiv', 'Romanov', 80001, '+380450202'),
		('Kateryna', 'Zakharchuk', 'Armenyvna', 80002, '+380450203'),
		('Dmytro', 'Horobets', 'Dmitrovych', 80002, '+380450204'),
		('Vasyl', 'Lukianenko', 'Vasylovych', 80003, '+380450205'),
        ('Ivan', 'Pivtorak', 'Ivanovych', 80004, '+380450220'),
		('Olena', 'Taran', 'Antonyvna', 80005, '+380450221'),
		('Roman', 'Savchenko', 'Romanovych', 80005, '+380450222'),
		('Mariya', 'Horpynko', 'Andriyvna', 80005, '+380450223'),
		('Taras', 'Zabuzhko', 'Tarasovych', 80006, '+380450224'),
		('Bohdan', 'Kozak', 'Bohdanovych', 80007, '+380450225');
        
INSERT INTO Operations (Operation_Type, ID_Document, Operation_Date)
VALUES 	
		('Додано', 10000, '2024-12-25'),
        ('Додано', 10001, '2024-12-25'),
        ('Додано', 10002, '2024-12-25'),
        ('Додано', 10003, '2024-12-25'),
        ('Додано', 10004, '2024-12-25'),
        ('Додано', 10005, '2024-12-26'),
        ('Додано', 10006, '2024-12-26'),
        ('Додано', 10007, '2024-12-26'),
        ('Додано', 10008, '2024-12-27'),
        ('Додано', 10009, '2024-12-27'),
        ('Додано', 10010, '2024-12-27'),
        ('Додано', 10011, '2024-12-27'),
        ('Додано', 10012, '2024-12-27'),
		('Видано', 10000, '2024-12-28'),
        ('Додано', 10013, '2024-12-28'),
        ('Додано', 10014, '2024-12-28'),
		('Повернено', 10000, '2024-12-29'),
		('Видано', 10001, '2024-12-29'),
        ('Додано', 10015, '2024-12-29'),
        ('Додано', 10016, '2024-12-29'),
        ('Додано', 10016, '2024-12-29'),
		('Видано', 10002, '2024-12-30'),
		('Повернено', 10002, '2024-12-31'),
        ('Додано', 10018, '2024-12-31'),
        ('Додано', 10019, '2024-12-31'),
        ('Додано', 10020, '2024-12-31'),
        ('Додано', 10021, '2024-12-31'),
		('Видано', 10003, '2025-01-01'),
		('Видано', 10004, '2025-01-01'),
		('Повернено', 10004, '2025-02-02'),
        ('Додано', 10022, '2025-02-02'),
        ('Додано', 10023, '2025-02-02'),
		('Видано', 10005, '2025-02-02'),
		('Видано', 10006, '2025-02-02'),
        ('Повернено', 10006, '2025-03-02'),
        ('Видано', 10004, '2025-03-02'),
        ('Повернено', 10005, '2025-03-02'),
        ('Видано', 10005, '2025-04-02'),
        ('Повернено', 10005, '2025-04-02'),
        ('Видано', 10005, '2025-05-02');

INSERT INTO Archive (ID_Operation, Operation_Type, ID_Document, ID_Employee, ID_Abonent, Record_Date)
VALUES 	
		(90000, 'Додано', 10000, 30000, NULL, '2018-12-25'),
        (90001, 'Додано', 10001, 30000, NULL, '2024-12-25'),
        (90002, 'Додано', 10002, 30000, NULL, '2024-12-25'),
        (90003, 'Додано', 10003, 30001, NULL, '2024-12-25'),
        (90004, 'Додано', 10004, 30001, NULL, '2024-12-25'),
        (90005, 'Додано', 10005, 30002, NULL, '2024-12-26'),
        (90006, 'Додано', 10006, 30002, NULL, '2024-12-26'),
        (90007, 'Додано', 10007, 30003, NULL, '2024-12-26'),
        (90008, 'Додано', 10008, 30000, NULL, '2024-12-27'),
        (90009, 'Додано', 10009, 30000, NULL, '2024-12-27'),
        (90010, 'Додано', 10010, 30001, NULL, '2024-12-27'),
        (90011, 'Додано', 10011, 30001, NULL, '2024-12-27'),
        (90012, 'Додано', 10012, 30001, NULL, '2024-12-27'),
		(90013, 'Видано', 10000, 30005, 40001,'2019-12-28'),
        (90014, 'Додано', 10013, 30002, NULL, '2024-12-28'),
        (90015, 'Додано', 10014, 30002, NULL, '2024-12-28'),
		(90016, 'Повернено', 10000, 30006, 40001, '2019-12-29'),
		(90017, 'Видано', 10001, 30006, 40002, '2024-12-29'),
        (90018, 'Додано', 10015, 30000, NULL, '2024-12-29'),
        (90019, 'Додано', 10016, 30001, NULL, '2024-12-29'),
        (90020, 'Додано', 10016, 30000, NULL, '2024-12-29'),
		(90021, 'Видано', 10002, 30005, 40003, '2024-12-30'),
		(90022, 'Повернено', 10002, 30006, 40003, '2024-12-31'),
        (90023, 'Додано', 10018, 30000, NULL, '2024-12-31'),
        (90024, 'Додано', 10019, 30000, NULL, '2024-12-31'),
        (90025, 'Додано', 10020, 30001, NULL, '2024-12-31'),
        (90026, 'Додано', 10021, 30001, NULL, '2024-12-31'),
		(90027, 'Видано', 10003, 30006, 40004, '2025-01-01'),
		(90028, 'Видано', 10004, 30006, 40005, '2025-01-01'),
		(90029, 'Повернено', 10004, 30005, 40005, '2025-02-02'),
        (90030, 'Додано', 10022, 30002, NULL, '2025-02-02'),
        (90031, 'Додано', 10023, 30003, NULL, '2025-02-02'),
		(90032, 'Видано', 10005, 30005, 40006, '2025-02-02'),
		(90033, 'Видано', 10006, 30005, 40007, '2025-02-02'),
        (90034, 'Повернено', 10006, 30006, 40007, '2025-03-02'),
        (90035, 'Видано', 10004, 30005, 40003, '2025-03-02'),
        (90036, 'Повернено', 10005, 30005, 40003, '2025-03-02'),
        (90037, 'Видано', 10005, 30002, 40004, '2025-04-02'),
        (90038, 'Повернено', 10005, 30001, 40004, '2025-04-02'),
        (90039, 'Видано', 10005, 30003, 40005, '2025-05-02');

CALL GetMostRequestedDocument();
CALL GetDocumentThemeCount('Financial Analysis');
CALL GetDocumentThemeName('IT_Security_Guidelines');
CALL GetDocumentMaxCopies();
CALL GetArchiveStatus();
CALL GetLastAbonentByDocument(10000);
CALL GetUnusedDocuments();
CALL GetDepartmentAbonents('HR');
CALL GetArchiveReport();
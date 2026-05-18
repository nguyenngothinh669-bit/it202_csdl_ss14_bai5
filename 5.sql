CREATE TABLE IF NOT EXISTS Departments (
    department_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS Beds (
    bed_id INT PRIMARY KEY,
    department_id INT NOT NULL,
    patient_id INT NULL,
    FOREIGN KEY (department_id) REFERENCES Departments(department_id)
);

CREATE TABLE IF NOT EXISTS Appointments (
    appointment_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_time DATETIME NOT NULL,
    department_id INT NOT NULL,
    bed_id INT NOT NULL,
    FOREIGN KEY (department_id) REFERENCES Departments(department_id),
    FOREIGN KEY (bed_id) REFERENCES Beds(bed_id)
);

TRUNCATE TABLE Appointments;
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE Beds;
TRUNCATE TABLE Departments;
SET FOREIGN_KEY_CHECKS = 1;

INSERT INTO Departments (department_id, name) VALUES 
(1, 'Emergency Room'),
(2, 'Cardiology');

INSERT INTO Beds (bed_id, department_id, patient_id) VALUES 
(101, 1, NULL),
(102, 1, 888),
(201, 2, 999);

DROP PROCEDURE IF EXISTS GetAvailableBed;

DELIMITER //

CREATE PROCEDURE GetAvailableBed(
    IN p_department_id INT,
    OUT p_bed_id INT
)
BEGIN
    SET p_bed_id = NULL;
    
    SELECT bed_id INTO p_bed_id
    FROM Beds
    WHERE department_id = p_department_id AND patient_id IS NULL
    LIMIT 1;
END //

DELIMITER ;

DROP PROCEDURE IF EXISTS AdmitEmergencyPatient;

DELIMITER //

CREATE PROCEDURE AdmitEmergencyPatient(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_time DATETIME,
    IN p_department_id INT,
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_bed_id INT;
    DECLARE v_is_hospitalized INT DEFAULT 0;
    DECLARE v_dept_exists INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_message = 'Error: System encountered an unexpected error!';
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_is_hospitalized 
    FROM Beds 
    WHERE patient_id = p_patient_id;

    IF v_is_hospitalized > 0 THEN
        ROLLBACK;
        SET p_status_message = 'Từ chối: Bệnh nhân đang lưu trú';
    ELSE
        SELECT COUNT(*) INTO v_dept_exists 
        FROM Departments 
        WHERE department_id = p_department_id;
        
        IF v_dept_exists = 0 THEN
            ROLLBACK;
            SET p_status_message = 'Từ chối: Khoa không tồn tại';
        ELSE
            CALL GetAvailableBed(p_department_id, v_bed_id);

            IF v_bed_id IS NULL THEN
                ROLLBACK;
                SET p_status_message = 'Từ chối: Khoa hiện đã hết giường';
            ELSE
                INSERT INTO Appointments (patient_id, doctor_id, appointment_time, department_id, bed_id)
                VALUES (p_patient_id, p_doctor_id, p_appointment_time, p_department_id, v_bed_id);

                UPDATE Beds 
                SET patient_id = p_patient_id 
                WHERE bed_id = v_bed_id;

                COMMIT;
                SET p_status_message = 'Đã nhập viện thành công';
            END IF;
        END IF;
    END IF;
END //

DELIMITER ; 


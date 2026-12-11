USE Electronic_Component_Testing_System;

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW IF EXISTS vw_test_summary;
DROP VIEW IF EXISTS vw_open_faults;
DROP VIEW IF EXISTS vw_supplier_quality;
DROP VIEW IF EXISTS vw_calibration_status;
DROP PROCEDURE IF EXISTS sp_finalize_test;
DROP PROCEDURE IF EXISTS sp_decide_batch;
DROP PROCEDURE IF EXISTS sp_complete_action;
DROP PROCEDURE IF EXISTS sp_unit_history;
DROP FUNCTION IF EXISTS fn_batch_pass_rate;
DROP TABLE IF EXISTS fault_audit_log;
DROP TABLE IF EXISTS corrective_action;
DROP TABLE IF EXISTS fault_analysis;
DROP TABLE IF EXISTS fault_report;
DROP TABLE IF EXISTS fault_type;
DROP TABLE IF EXISTS test_measurement;
DROP TABLE IF EXISTS test_record;
DROP TABLE IF EXISTS test_parameter;
DROP TABLE IF EXISTS test_type;
DROP TABLE IF EXISTS calibration;
DROP TABLE IF EXISTS equipment;
DROP TABLE IF EXISTS employee;
DROP TABLE IF EXISTS component_unit;
DROP TABLE IF EXISTS batch;
DROP TABLE IF EXISTS component;
DROP TABLE IF EXISTS component_category;
DROP TABLE IF EXISTS supplier;
DROP TABLE IF EXISTS manufacturer;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE manufacturer (
    manufacturer_id   INT AUTO_INCREMENT PRIMARY KEY,
    name              VARCHAR(100) NOT NULL UNIQUE,
    country           VARCHAR(50)  NOT NULL,
    contact_email     VARCHAR(100)
);

CREATE TABLE supplier (
    supplier_id       INT AUTO_INCREMENT PRIMARY KEY,
    name              VARCHAR(100) NOT NULL UNIQUE,
    city              VARCHAR(50),
    phone             VARCHAR(20),
    email             VARCHAR(100)
);

CREATE TABLE component_category (
    category_id       INT AUTO_INCREMENT PRIMARY KEY,
    category_name     VARCHAR(50) NOT NULL UNIQUE,
    description       VARCHAR(200)
);

CREATE TABLE component (
    component_id      INT AUTO_INCREMENT PRIMARY KEY,
    part_number       VARCHAR(40)  NOT NULL UNIQUE,
    component_name    VARCHAR(100) NOT NULL,
    category_id       INT NOT NULL,
    manufacturer_id   INT NOT NULL,
    package_type      VARCHAR(30),
    FOREIGN KEY (category_id)     REFERENCES component_category(category_id),
    FOREIGN KEY (manufacturer_id) REFERENCES manufacturer(manufacturer_id)
);

CREATE TABLE batch (
    batch_id          INT AUTO_INCREMENT PRIMARY KEY,
    batch_code        VARCHAR(30) NOT NULL UNIQUE,
    component_id      INT NOT NULL,
    supplier_id       INT NOT NULL,
    received_date     DATE NOT NULL,
    quantity          INT  NOT NULL,
    batch_status      ENUM('Received','Under Test','Accepted','Rejected')
                      NOT NULL DEFAULT 'Received',
    CHECK (quantity > 0),
    FOREIGN KEY (component_id) REFERENCES component(component_id),
    FOREIGN KEY (supplier_id)  REFERENCES supplier(supplier_id)
);

CREATE TABLE component_unit (
    unit_id           INT AUTO_INCREMENT PRIMARY KEY,
    serial_no         VARCHAR(40) NOT NULL UNIQUE,
    batch_id          INT NOT NULL,
    unit_status       ENUM('Untested','Testing','Passed','Failed')
                      NOT NULL DEFAULT 'Untested',
    FOREIGN KEY (batch_id) REFERENCES batch(batch_id)
);

CREATE TABLE employee (
    employee_id       INT AUTO_INCREMENT PRIMARY KEY,
    full_name         VARCHAR(100) NOT NULL,
    role              ENUM('Technician','Test Engineer','Fault Analyst','Quality Manager')
                      NOT NULL,
    email             VARCHAR(100) NOT NULL UNIQUE,
    hire_date         DATE NOT NULL
);

CREATE TABLE equipment (
    equipment_id      INT AUTO_INCREMENT PRIMARY KEY,
    asset_code        VARCHAR(30)  NOT NULL UNIQUE,
    equipment_name    VARCHAR(100) NOT NULL,
    location          VARCHAR(50),
    equipment_status  ENUM('Available','Under Maintenance','Retired')
                      NOT NULL DEFAULT 'Available'
);

CREATE TABLE calibration (
    calibration_id    INT AUTO_INCREMENT PRIMARY KEY,
    equipment_id      INT NOT NULL,
    calibration_date  DATE NOT NULL,
    next_due_date     DATE NOT NULL,
    performed_by      INT NOT NULL,
    calibration_result ENUM('Pass','Fail') NOT NULL,
    CHECK (next_due_date > calibration_date),
    FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    FOREIGN KEY (performed_by) REFERENCES employee(employee_id)
);

CREATE TABLE test_type (
    test_type_id      INT AUTO_INCREMENT PRIMARY KEY,
    test_name         VARCHAR(80) NOT NULL UNIQUE,
    description       VARCHAR(200)
);

CREATE TABLE test_parameter (
    parameter_id      INT AUTO_INCREMENT PRIMARY KEY,
    component_id      INT NOT NULL,
    test_type_id      INT NOT NULL,
    parameter_name    VARCHAR(80) NOT NULL,
    unit_of_measure   VARCHAR(20) NOT NULL,
    min_value         DECIMAL(12,4) NOT NULL,
    max_value         DECIMAL(12,4) NOT NULL,
    UNIQUE (component_id, test_type_id, parameter_name),
    CHECK (min_value <= max_value),
    FOREIGN KEY (component_id) REFERENCES component(component_id),
    FOREIGN KEY (test_type_id) REFERENCES test_type(test_type_id)
);

CREATE TABLE test_record (
    record_id         INT AUTO_INCREMENT PRIMARY KEY,
    unit_id           INT NOT NULL,
    test_type_id      INT NOT NULL,
    equipment_id      INT NOT NULL,
    tested_by         INT NOT NULL,
    test_datetime     DATETIME NOT NULL,
    overall_result    ENUM('PENDING','PASS','FAIL') NOT NULL DEFAULT 'PENDING',
    remarks           VARCHAR(250),
    FOREIGN KEY (unit_id)      REFERENCES component_unit(unit_id),
    FOREIGN KEY (test_type_id) REFERENCES test_type(test_type_id),
    FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id),
    FOREIGN KEY (tested_by)    REFERENCES employee(employee_id)
);

CREATE TABLE test_measurement (
    measurement_id    INT AUTO_INCREMENT PRIMARY KEY,
    record_id         INT NOT NULL,
    parameter_id      INT NOT NULL,
    measured_value    DECIMAL(12,4) NOT NULL,
    result            ENUM('PASS','FAIL') NOT NULL DEFAULT 'PASS',
    UNIQUE (record_id, parameter_id),
    FOREIGN KEY (record_id)    REFERENCES test_record(record_id),
    FOREIGN KEY (parameter_id) REFERENCES test_parameter(parameter_id)
);

CREATE TABLE fault_type (
    fault_type_id     INT AUTO_INCREMENT PRIMARY KEY,
    fault_code        VARCHAR(10) NOT NULL UNIQUE,
    fault_name        VARCHAR(80) NOT NULL,
    description       VARCHAR(200)
);

CREATE TABLE fault_report (
    fault_id          INT AUTO_INCREMENT PRIMARY KEY,
    record_id         INT NOT NULL,
    fault_type_id     INT NOT NULL,
    reported_by       INT NOT NULL,
    reported_date     DATE NOT NULL,
    severity          ENUM('Low','Medium','High','Critical') NOT NULL,
    fault_status      ENUM('Open','Under Analysis','Action Pending','Closed')
                      NOT NULL DEFAULT 'Open',
    symptom           VARCHAR(250) NOT NULL,
    UNIQUE (record_id, fault_type_id),
    FOREIGN KEY (record_id)     REFERENCES test_record(record_id),
    FOREIGN KEY (fault_type_id) REFERENCES fault_type(fault_type_id),
    FOREIGN KEY (reported_by)   REFERENCES employee(employee_id)
);

CREATE TABLE fault_analysis (
    analysis_id       INT AUTO_INCREMENT PRIMARY KEY,
    fault_id          INT NOT NULL UNIQUE,
    analyst_id        INT NOT NULL,
    analysis_date     DATE NOT NULL,
    analysis_method   VARCHAR(100) NOT NULL,
    root_cause        VARCHAR(250) NOT NULL,
    root_cause_category ENUM('Design','Material','Manufacturing','Handling',
                             'Environment','Unknown') NOT NULL,
    FOREIGN KEY (fault_id)   REFERENCES fault_report(fault_id),
    FOREIGN KEY (analyst_id) REFERENCES employee(employee_id)
);

CREATE TABLE corrective_action (
    action_id         INT AUTO_INCREMENT PRIMARY KEY,
    analysis_id       INT NOT NULL,
    action_description VARCHAR(250) NOT NULL,
    assigned_to       INT NOT NULL,
    due_date          DATE NOT NULL,
    completed_date    DATE,
    action_status     ENUM('Pending','In Progress','Completed')
                      NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (analysis_id) REFERENCES fault_analysis(analysis_id),
    FOREIGN KEY (assigned_to) REFERENCES employee(employee_id)
);

CREATE TABLE fault_audit_log (
    log_id            INT AUTO_INCREMENT PRIMARY KEY,
    fault_id          INT NOT NULL,
    old_status        VARCHAR(20),
    new_status        VARCHAR(20),
    changed_at        TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    changed_by        VARCHAR(100),
    FOREIGN KEY (fault_id) REFERENCES fault_report(fault_id)
);

CREATE INDEX idx_record_datetime ON test_record(test_datetime);
CREATE INDEX idx_record_result   ON test_record(overall_result);
CREATE INDEX idx_fault_status    ON fault_report(fault_status, severity);

DELIMITER $$

CREATE FUNCTION fn_batch_pass_rate(p_batch_id INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_rate DECIMAL(5,2);
    SELECT ROUND(100 * SUM(tr.overall_result = 'PASS') / COUNT(*), 2)
      INTO v_rate
      FROM test_record tr
      JOIN component_unit cu ON cu.unit_id = tr.unit_id
     WHERE cu.batch_id = p_batch_id
       AND tr.overall_result <> 'PENDING';
    RETURN v_rate;
END$$

CREATE TRIGGER trg_record_check_equipment
BEFORE INSERT ON test_record
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_cal_result VARCHAR(10);
    DECLARE v_due DATE;

    SELECT equipment_status INTO v_status
      FROM equipment WHERE equipment_id = NEW.equipment_id;

    IF v_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Equipment is not available for testing';
    END IF;

    SET v_due = (SELECT next_due_date FROM calibration
                  WHERE equipment_id = NEW.equipment_id
                    AND calibration_date <= DATE(NEW.test_datetime)
                  ORDER BY calibration_date DESC, calibration_id DESC LIMIT 1);
    SET v_cal_result = (SELECT calibration_result FROM calibration
                  WHERE equipment_id = NEW.equipment_id
                    AND calibration_date <= DATE(NEW.test_datetime)
                  ORDER BY calibration_date DESC, calibration_id DESC LIMIT 1);

    IF v_due IS NULL OR v_cal_result <> 'Pass'
       OR v_due < DATE(NEW.test_datetime) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Equipment calibration is missing, failed or expired';
    END IF;
END$$

CREATE TRIGGER trg_record_after_insert
AFTER INSERT ON test_record
FOR EACH ROW
BEGIN
    UPDATE component_unit
       SET unit_status = 'Testing'
     WHERE unit_id = NEW.unit_id AND unit_status <> 'Failed';

    UPDATE batch
       SET batch_status = 'Under Test'
     WHERE batch_id = (SELECT batch_id FROM component_unit
                        WHERE unit_id = NEW.unit_id)
       AND batch_status = 'Received';
END$$

CREATE TRIGGER trg_measurement_evaluate
BEFORE INSERT ON test_measurement
FOR EACH ROW
BEGIN
    DECLARE v_valid INT;
    DECLARE v_min DECIMAL(12,4);
    DECLARE v_max DECIMAL(12,4);

    SELECT COUNT(*) INTO v_valid
      FROM test_record tr
      JOIN component_unit cu ON cu.unit_id = tr.unit_id
      JOIN batch b           ON b.batch_id = cu.batch_id
      JOIN test_parameter tp ON tp.component_id = b.component_id
                            AND tp.test_type_id = tr.test_type_id
     WHERE tr.record_id = NEW.record_id
       AND tp.parameter_id = NEW.parameter_id;

    IF v_valid = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Parameter does not belong to this component and test type';
    END IF;

    SELECT min_value, max_value INTO v_min, v_max
      FROM test_parameter WHERE parameter_id = NEW.parameter_id;

    SET NEW.result = IF(NEW.measured_value BETWEEN v_min AND v_max, 'PASS', 'FAIL');
END$$

CREATE TRIGGER trg_measurement_after_insert
AFTER INSERT ON test_measurement
FOR EACH ROW
BEGIN
    IF NEW.result = 'FAIL' THEN
        UPDATE test_record SET overall_result = 'FAIL'
         WHERE record_id = NEW.record_id;
    END IF;
END$$

CREATE TRIGGER trg_record_after_update
AFTER UPDATE ON test_record
FOR EACH ROW
BEGIN
    DECLARE v_fail INT;
    DECLARE v_pending INT;

    SELECT COALESCE(SUM(overall_result = 'FAIL'), 0),
           COALESCE(SUM(overall_result = 'PENDING'), 0)
      INTO v_fail, v_pending
      FROM test_record WHERE unit_id = NEW.unit_id;

    UPDATE component_unit
       SET unit_status = CASE WHEN v_fail > 0 THEN 'Failed'
                              WHEN v_pending > 0 THEN 'Testing'
                              ELSE 'Passed' END
     WHERE unit_id = NEW.unit_id;
END$$

CREATE TRIGGER trg_fault_check_failed_test
BEFORE INSERT ON fault_report
FOR EACH ROW
BEGIN
    DECLARE v_result VARCHAR(10);

    SELECT overall_result INTO v_result
      FROM test_record WHERE record_id = NEW.record_id;

    IF v_result <> 'FAIL' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Fault can be reported only for a FAILED test';
    END IF;
END$$

CREATE TRIGGER trg_analysis_after_insert
AFTER INSERT ON fault_analysis
FOR EACH ROW
BEGIN
    UPDATE fault_report SET fault_status = 'Under Analysis'
     WHERE fault_id = NEW.fault_id;
END$$

CREATE TRIGGER trg_action_after_insert
AFTER INSERT ON corrective_action
FOR EACH ROW
BEGIN
    UPDATE fault_report fr
      JOIN fault_analysis fa ON fa.fault_id = fr.fault_id
       SET fr.fault_status = 'Action Pending'
     WHERE fa.analysis_id = NEW.analysis_id;
END$$

CREATE TRIGGER trg_action_after_update
AFTER UPDATE ON corrective_action
FOR EACH ROW
BEGIN
    DECLARE v_open INT;

    SELECT COUNT(*) INTO v_open
      FROM corrective_action
     WHERE analysis_id = NEW.analysis_id
       AND action_status <> 'Completed';

    IF v_open = 0 THEN
        UPDATE fault_report fr
          JOIN fault_analysis fa ON fa.fault_id = fr.fault_id
           SET fr.fault_status = 'Closed'
         WHERE fa.analysis_id = NEW.analysis_id;
    END IF;
END$$

CREATE TRIGGER trg_fault_audit
AFTER UPDATE ON fault_report
FOR EACH ROW
BEGIN
    IF OLD.fault_status <> NEW.fault_status THEN
        INSERT INTO fault_audit_log (fault_id, old_status, new_status, changed_by)
        VALUES (NEW.fault_id, OLD.fault_status, NEW.fault_status, CURRENT_USER());
    END IF;
END$$

CREATE PROCEDURE sp_finalize_test(IN p_record_id INT)
BEGIN
    DECLARE v_required INT;
    DECLARE v_done INT;
    DECLARE v_failed INT;

    SELECT COUNT(*) INTO v_required
      FROM test_record tr
      JOIN component_unit cu ON cu.unit_id = tr.unit_id
      JOIN batch b           ON b.batch_id = cu.batch_id
      JOIN test_parameter tp ON tp.component_id = b.component_id
                            AND tp.test_type_id = tr.test_type_id
     WHERE tr.record_id = p_record_id;

    SELECT COUNT(*), COALESCE(SUM(result = 'FAIL'), 0)
      INTO v_done, v_failed
      FROM test_measurement WHERE record_id = p_record_id;

    IF v_failed > 0 THEN
        UPDATE test_record SET overall_result = 'FAIL' WHERE record_id = p_record_id;
    ELSEIF v_required = 0 OR v_done < v_required THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Test is incomplete: measurements are missing';
    ELSE
        UPDATE test_record SET overall_result = 'PASS' WHERE record_id = p_record_id;
    END IF;
END$$

CREATE PROCEDURE sp_decide_batch(IN p_batch_id INT, IN p_min_pass_rate DECIMAL(5,2))
BEGIN
    DECLARE v_rate DECIMAL(5,2);
    DECLARE v_pending INT;

    SET v_rate = fn_batch_pass_rate(p_batch_id);

    SELECT COUNT(*) INTO v_pending
      FROM test_record tr
      JOIN component_unit cu ON cu.unit_id = tr.unit_id
     WHERE cu.batch_id = p_batch_id AND tr.overall_result = 'PENDING';

    IF v_rate IS NULL OR v_pending > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Batch has no completed tests or still has pending tests';
    END IF;

    UPDATE batch
       SET batch_status = IF(v_rate >= p_min_pass_rate, 'Accepted', 'Rejected')
     WHERE batch_id = p_batch_id;

    SELECT batch_code, v_rate AS pass_rate_percent, batch_status
      FROM batch WHERE batch_id = p_batch_id;
END$$

CREATE PROCEDURE sp_complete_action(IN p_action_id INT, IN p_date DATE)
BEGIN
    UPDATE corrective_action
       SET action_status = 'Completed', completed_date = p_date
     WHERE action_id = p_action_id;
END$$

CREATE PROCEDURE sp_unit_history(IN p_serial_no VARCHAR(40))
BEGIN
    SELECT cu.serial_no, tt.test_name, tr.test_datetime, tp.parameter_name,
           tm.measured_value, tp.unit_of_measure,
           tp.min_value, tp.max_value, tm.result
      FROM component_unit cu
      JOIN test_record tr      ON tr.unit_id = cu.unit_id
      JOIN test_type tt        ON tt.test_type_id = tr.test_type_id
      JOIN test_measurement tm ON tm.record_id = tr.record_id
      JOIN test_parameter tp   ON tp.parameter_id = tm.parameter_id
     WHERE cu.serial_no = p_serial_no
     ORDER BY tr.test_datetime, tp.parameter_id;
END$$

DELIMITER ;

INSERT INTO manufacturer (manufacturer_id, name, country, contact_email) VALUES
(1,'Voltedge Semiconductors','India','support@voltedge.example'),
(2,'Nippon Passive Works','Japan','sales@nipponpassive.example'),
(3,'Silicon Rhine GmbH','Germany','info@siliconrhine.example'),
(4,'BrightChip Optoelectronics','Taiwan','qa@brightchip.example');

INSERT INTO supplier (supplier_id, name, city, phone, email) VALUES
(1,'Chennai Electro Traders','Chennai','9000000001','orders@cet.example'),
(2,'Madurai Component Hub','Madurai','9000000002','hello@mch.example'),
(3,'Bengaluru Tech Supplies','Bengaluru','9000000003','sales@bts.example');

INSERT INTO component_category (category_id, category_name, description) VALUES
(1,'Resistor','Passive current limiting device'),
(2,'Capacitor','Passive energy storage device'),
(3,'Diode','Two terminal semiconductor'),
(4,'Transistor','Switching and amplifying device'),
(5,'Integrated Circuit','Analog or digital IC'),
(6,'LED','Light emitting diode');

INSERT INTO component (component_id, part_number, component_name, category_id, manufacturer_id, package_type) VALUES
(1,'RES-10K-025W','10 kOhm 0.25 W Resistor',1,2,'Axial'),
(2,'CAP-100UF-25V','100 uF 25 V Electrolytic Capacitor',2,2,'Radial'),
(3,'1N4007','1 A Rectifier Diode',3,3,'DO-41'),
(4,'BC547','NPN General Purpose Transistor',4,1,'TO-92'),
(5,'LM7805','5 V Voltage Regulator',5,3,'TO-220'),
(6,'LED-5MM-RED','5 mm Red LED',6,4,'5mm THT');

INSERT INTO batch (batch_id, batch_code, component_id, supplier_id, received_date, quantity) VALUES
(1,'BT-2026-001',1,1,'2026-08-03',5000),
(2,'BT-2026-002',2,2,'2026-08-10',2000),
(3,'BT-2026-003',3,3,'2026-09-01',3000),
(4,'BT-2026-004',4,1,'2026-09-15',4000),
(5,'BT-2026-005',5,3,'2026-10-05',1000),
(6,'BT-2026-006',6,2,'2026-10-20',2500);

INSERT INTO component_unit (unit_id, serial_no, batch_id) VALUES
(1,'RES-001-01',1),(2,'RES-001-02',1),
(3,'CAP-002-01',2),(4,'CAP-002-02',2),
(5,'DIO-003-01',3),(6,'DIO-003-02',3),
(7,'TRN-004-01',4),(8,'TRN-004-02',4),
(9,'REG-005-01',5),(10,'REG-005-02',5),
(11,'LED-006-01',6),(12,'LED-006-02',6);

INSERT INTO employee (employee_id, full_name, role, email, hire_date) VALUES
(1,'Arun Kumar','Technician','arun@lab.example','2022-06-01'),
(2,'Priya Raman','Test Engineer','priya@lab.example','2021-03-15'),
(3,'Karthik Selvam','Fault Analyst','karthik@lab.example','2020-01-20'),
(4,'Divya Lakshmi','Quality Manager','divya@lab.example','2018-11-05'),
(5,'Mohammed Irfan','Technician','irfan@lab.example','2023-07-10');

INSERT INTO equipment (equipment_id, asset_code, equipment_name, location, equipment_status) VALUES
(1,'EQ-DMM-01','Digital Multimeter','Lab A','Available'),
(2,'EQ-LCR-01','LCR Meter','Lab A','Available'),
(3,'EQ-CT-01','Semiconductor Curve Tracer','Lab B','Available'),
(4,'EQ-THC-01','Thermal Chamber','Lab C','Available'),
(5,'EQ-LUX-01','Photometer','Lab B','Available'),
(6,'EQ-OSC-01','Digital Oscilloscope','Lab A','Under Maintenance');

INSERT INTO calibration (equipment_id, calibration_date, next_due_date, performed_by, calibration_result) VALUES
(1,'2026-07-01','2027-07-01',2,'Pass'),
(2,'2026-07-02','2027-07-02',2,'Pass'),
(3,'2026-06-15','2027-06-15',2,'Pass'),
(4,'2026-08-01','2027-02-01',2,'Pass'),
(5,'2026-06-10','2026-12-10',2,'Pass'),
(6,'2025-09-01','2026-09-01',2,'Pass');

INSERT INTO test_type (test_type_id, test_name, description) VALUES
(1,'Electrical Parametric Test','Checks electrical values against datasheet limits'),
(2,'Thermal Stress Test','Checks behaviour under heat'),
(3,'Endurance Test','Checks performance after long operation');

INSERT INTO test_parameter (parameter_id, component_id, test_type_id, parameter_name, unit_of_measure, min_value, max_value) VALUES
(1,1,1,'Resistance','kOhm',9.5,10.5),
(2,1,2,'Temperature Rise','deg C',0,40),
(3,2,1,'Capacitance','uF',80,120),
(4,2,1,'ESR','Ohm',0,0.5),
(5,3,1,'Forward Voltage','V',0.6,1.1),
(6,3,1,'Reverse Leakage Current','uA',0,5),
(7,4,1,'DC Current Gain','hFE',110,800),
(8,4,1,'Collector-Emitter Saturation Voltage','V',0,0.25),
(9,5,1,'Output Voltage','V',4.8,5.2),
(10,5,2,'Case Temperature','deg C',0,85),
(11,6,1,'Forward Voltage','V',1.8,2.4),
(12,6,3,'Brightness Retention','%',70,100);

INSERT INTO test_record (record_id, unit_id, test_type_id, equipment_id, tested_by, test_datetime) VALUES
(1,1,1,1,1,'2026-08-05 10:00:00'),
(2,2,2,4,1,'2026-08-06 11:30:00'),
(3,3,1,2,5,'2026-08-12 09:15:00'),
(4,4,1,2,5,'2026-08-12 09:45:00'),
(5,5,1,3,1,'2026-09-03 14:00:00'),
(6,6,1,3,1,'2026-09-03 14:30:00'),
(7,7,1,3,5,'2026-09-17 10:20:00'),
(8,8,1,3,5,'2026-09-17 10:50:00'),
(9,9,1,1,2,'2026-10-07 15:00:00'),
(10,10,2,4,2,'2026-10-08 16:00:00'),
(11,11,1,1,1,'2026-10-22 11:00:00'),
(12,12,3,5,1,'2026-11-05 12:00:00');

INSERT INTO test_measurement (record_id, parameter_id, measured_value) VALUES
(1,1,10.02),
(2,2,32.5),
(3,3,102.4),(3,4,0.21),
(4,3,64.8),(4,4,1.35),
(5,5,0.93),(5,6,1.2),
(6,5,0.95),(6,6,18.7),
(7,7,290),(7,8,0.12),
(8,7,72),(8,8,0.19),
(9,9,5.03),
(10,10,97.5),
(11,11,2.05),
(12,12,61.0);

CALL sp_finalize_test(1);
CALL sp_finalize_test(2);
CALL sp_finalize_test(3);
CALL sp_finalize_test(4);
CALL sp_finalize_test(5);
CALL sp_finalize_test(6);
CALL sp_finalize_test(7);
CALL sp_finalize_test(8);
CALL sp_finalize_test(9);
CALL sp_finalize_test(10);
CALL sp_finalize_test(11);
CALL sp_finalize_test(12);

INSERT INTO fault_type (fault_type_id, fault_code, fault_name, description) VALUES
(1,'F-PD','Parameter Drift','Value outside the specified tolerance'),
(2,'F-LK','Excess Leakage','Leakage current above the limit'),
(3,'F-OH','Overheating','Temperature above the safe limit'),
(4,'F-LG','Low Gain','Current gain below the limit'),
(5,'F-OD','Optical Degradation','Loss of light output'),
(6,'F-OC','Open Circuit','No electrical continuity');

INSERT INTO fault_report (fault_id, record_id, fault_type_id, reported_by, reported_date, severity, symptom) VALUES
(1,4,1,5,'2026-08-12','High','Low capacitance and high ESR'),
(2,6,2,1,'2026-09-03','Critical','Reverse leakage far above limit'),
(3,8,4,5,'2026-09-17','Medium','hFE below minimum'),
(4,10,3,2,'2026-10-08','Critical','Regulator case temperature too high'),
(5,12,5,1,'2026-11-05','Low','Brightness dropped after endurance run');

INSERT INTO fault_analysis (analysis_id, fault_id, analyst_id, analysis_date, analysis_method, root_cause, root_cause_category) VALUES
(1,1,3,'2026-08-14','Visual inspection and ESR sweep','Electrolyte dried due to poor sealing','Manufacturing'),
(2,2,3,'2026-09-06','Curve tracing and decapsulation','Contamination on the semiconductor die','Material'),
(3,3,3,'2026-09-20','Curve tracing','Wafer process variation','Manufacturing'),
(4,4,3,'2026-10-12','Thermal imaging','Poor die attach causing high thermal resistance','Manufacturing');

INSERT INTO corrective_action (action_id, analysis_id, action_description, assigned_to, due_date) VALUES
(1,1,'Return batch and ask supplier for a sealing process report',4,'2026-08-28'),
(2,2,'Quarantine batch and raise a supplier complaint',4,'2026-09-20'),
(3,2,'Increase sample size for incoming leakage test',2,'2026-09-25'),
(4,3,'Screen transistor gain during incoming inspection',2,'2026-10-05'),
(5,4,'Request die attach X-ray report from manufacturer',4,'2026-10-30');

CALL sp_complete_action(1,'2026-08-25');
CALL sp_complete_action(2,'2026-09-18');
CALL sp_complete_action(3,'2026-09-24');
CALL sp_complete_action(4,'2026-10-04');

CREATE VIEW vw_test_summary AS
SELECT tr.record_id, cu.serial_no, c.part_number, b.batch_code,
       tt.test_name, e.equipment_name, em.full_name AS tested_by,
       tr.test_datetime, tr.overall_result
  FROM test_record tr
  JOIN component_unit cu ON cu.unit_id = tr.unit_id
  JOIN batch b           ON b.batch_id = cu.batch_id
  JOIN component c       ON c.component_id = b.component_id
  JOIN test_type tt      ON tt.test_type_id = tr.test_type_id
  JOIN equipment e       ON e.equipment_id = tr.equipment_id
  JOIN employee em       ON em.employee_id = tr.tested_by;

CREATE VIEW vw_open_faults AS
SELECT fr.fault_id, c.part_number, b.batch_code, ft.fault_name,
       fr.severity, fr.fault_status, fr.reported_date
  FROM fault_report fr
  JOIN fault_type ft     ON ft.fault_type_id = fr.fault_type_id
  JOIN test_record tr    ON tr.record_id = fr.record_id
  JOIN component_unit cu ON cu.unit_id = tr.unit_id
  JOIN batch b           ON b.batch_id = cu.batch_id
  JOIN component c       ON c.component_id = b.component_id
 WHERE fr.fault_status <> 'Closed';

CREATE VIEW vw_supplier_quality AS
SELECT s.supplier_id, s.name AS supplier_name,
       COUNT(tr.record_id) AS total_tests,
       COALESCE(SUM(tr.overall_result = 'FAIL'), 0) AS failed_tests,
       ROUND(100 * SUM(tr.overall_result = 'FAIL')
             / NULLIF(COUNT(tr.record_id), 0), 2) AS failure_rate_percent
  FROM supplier s
  LEFT JOIN batch b           ON b.supplier_id = s.supplier_id
  LEFT JOIN component_unit cu ON cu.batch_id = b.batch_id
  LEFT JOIN test_record tr    ON tr.unit_id = cu.unit_id
                             AND tr.overall_result <> 'PENDING'
 GROUP BY s.supplier_id, s.name;

CREATE VIEW vw_calibration_status AS
SELECT e.asset_code, e.equipment_name, e.equipment_status,
       MAX(cal.next_due_date) AS next_due_date,
       DATEDIFF(MAX(cal.next_due_date), CURDATE()) AS days_remaining
  FROM equipment e
  LEFT JOIN calibration cal ON cal.equipment_id = e.equipment_id
 GROUP BY e.equipment_id, e.asset_code, e.equipment_name, e.equipment_status;

SELECT * FROM vw_test_summary ORDER BY test_datetime;

SELECT cu.serial_no, tp.parameter_name, tm.measured_value,
       tp.min_value, tp.max_value, tp.unit_of_measure
  FROM test_measurement tm
  JOIN test_parameter tp ON tp.parameter_id = tm.parameter_id
  JOIN test_record tr    ON tr.record_id = tm.record_id
  JOIN component_unit cu ON cu.unit_id = tr.unit_id
 WHERE tm.result = 'FAIL'
 ORDER BY cu.serial_no;

SELECT * FROM vw_open_faults;

SELECT ft.fault_name, COUNT(fr.fault_id) AS total_faults
  FROM fault_type ft
  LEFT JOIN fault_report fr ON fr.fault_type_id = ft.fault_type_id
 GROUP BY ft.fault_type_id, ft.fault_name
 ORDER BY total_faults DESC, ft.fault_name;

SELECT supplier_name, total_tests, failed_tests, failure_rate_percent,
       RANK() OVER (ORDER BY failure_rate_percent) AS quality_rank
  FROM vw_supplier_quality;

SELECT batch_code, fn_batch_pass_rate(batch_id) AS pass_rate_percent
  FROM batch;

SELECT em.full_name, em.role, COUNT(tr.record_id) AS tests_done
  FROM employee em
  LEFT JOIN test_record tr ON tr.tested_by = em.employee_id
 GROUP BY em.employee_id, em.full_name, em.role
 ORDER BY tests_done DESC;

SELECT root_cause_category, COUNT(*) AS occurrences
  FROM fault_analysis
 GROUP BY root_cause_category
 ORDER BY occurrences DESC;

SELECT ca.action_id, ca.action_description, em.full_name, ca.due_date,
       DATEDIFF(CURDATE(), ca.due_date) AS days_overdue
  FROM corrective_action ca
  JOIN employee em ON em.employee_id = ca.assigned_to
 WHERE ca.action_status <> 'Completed'
   AND ca.due_date < CURDATE();

SELECT fault_id, severity, symptom
  FROM fault_report fr
 WHERE NOT EXISTS (SELECT 1 FROM fault_analysis fa
                    WHERE fa.fault_id = fr.fault_id);

SELECT * FROM vw_calibration_status ORDER BY days_remaining;

SELECT DATE_FORMAT(test_datetime, '%Y-%m') AS test_month,
       SUM(overall_result = 'PASS') AS passed,
       SUM(overall_result = 'FAIL') AS failed
  FROM test_record
 GROUP BY DATE_FORMAT(test_datetime, '%Y-%m')
 ORDER BY test_month;

CALL sp_unit_history('DIO-003-02');
CALL sp_decide_batch(1, 90.00);
CALL sp_decide_batch(3, 90.00);

SELECT * FROM fault_audit_log ORDER BY log_id;
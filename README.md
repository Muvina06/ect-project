# Electronic Component Testing and Fault Analysis Management System

A MySQL database project that manages incoming electronic components, records the tests performed on them, and tracks every failure from the first report to the final corrective action.

**Author:** MUVINA S
**Database:** `Electronic_Component_Testing_System`
**Tool:** MySQL Workbench with MySQL Server 8.0

---

## 1. Project Overview

Electronic components arrive in batches from suppliers. A few sample units from each batch are tested on calibrated equipment. Each reading is compared with the allowed limits. If a reading is outside the limits, the test fails, a fault is reported, an analyst finds the root cause, and a corrective action is assigned. When all actions are done, the fault is closed.

This database stores that whole process and enforces the rules automatically with triggers.

## 2. Workflow

```
Batch received -> Sample units picked -> Test on calibrated equipment
-> Readings checked against limits -> PASS / FAIL
-> Fault report (FAIL only) -> Root cause analysis
-> Corrective action -> Fault closed -> Batch accepted or rejected
```

## 3. Database Design

### Tables (18)

| Module | Tables |
|---|---|
| Components and stock | `manufacturer`, `supplier`, `component_category`, `component`, `batch`, `component_unit` |
| Staff and lab equipment | `employee`, `equipment`, `calibration` |
| Testing | `test_type`, `test_parameter`, `test_record`, `test_measurement` |
| Fault analysis | `fault_type`, `fault_report`, `fault_analysis`, `corrective_action`, `fault_audit_log` |

### Relationships

| Parent table | Child table | Type |
|---|---|---|
| manufacturer | component | 1 : M |
| component_category | component | 1 : M |
| component | batch, test_parameter | 1 : M |
| supplier | batch | 1 : M |
| batch | component_unit | 1 : M |
| component_unit | test_record | 1 : M |
| test_type | test_record, test_parameter | 1 : M |
| employee | test_record, fault_report, fault_analysis, corrective_action, calibration | 1 : M |
| equipment | test_record, calibration | 1 : M |
| test_record | test_measurement, fault_report | 1 : M |
| test_parameter | test_measurement | 1 : M |
| fault_type | fault_report | 1 : M |
| fault_report | fault_analysis | 1 : 1 |
| fault_analysis | corrective_action | 1 : M |
| fault_report | fault_audit_log | 1 : M |

`test_record` and `test_parameter` have a many to many relationship, which is resolved by the `test_measurement` table.

### ER Diagram

![ER Diagram](Diagram/er_diagram.png)

## 4. Features

- Primary keys, foreign keys, unique, check and default constraints
- Indexes on test date, test result and fault status
- **1 function:** `fn_batch_pass_rate`
- **4 stored procedures:** `sp_finalize_test`, `sp_decide_batch`, `sp_complete_action`, `sp_unit_history`
- **10 triggers** for validation and automatic status updates
- **4 views:** `vw_test_summary`, `vw_open_faults`, `vw_supplier_quality`, `vw_calibration_status`
- 12 analysis queries using joins, grouping, subqueries and window functions
- Sample data for every table

### Triggers

| Trigger | Purpose |
|---|---|
| `trg_record_check_equipment` | Blocks a test if the equipment is unavailable or its calibration is missing, failed or expired |
| `trg_record_after_insert` | Marks the unit and batch as being tested |
| `trg_measurement_evaluate` | Checks the parameter belongs to the component and test type, then sets PASS or FAIL |
| `trg_measurement_after_insert` | Fails the whole test if any reading fails |
| `trg_record_after_update` | Keeps the unit status in step with its test results |
| `trg_fault_check_failed_test` | Allows a fault report only against a FAILED test |
| `trg_analysis_after_insert` | Sets the fault to Under Analysis |
| `trg_action_after_insert` | Sets the fault to Action Pending |
| `trg_action_after_update` | Closes the fault when every action is completed |
| `trg_fault_audit` | Records every fault status change in `fault_audit_log` |

## 5. Sample Data

| Table | Rows |
|---|---|
| manufacturer | 4 |
| supplier | 3 |
| component_category | 6 |
| component | 6 |
| batch | 6 |
| component_unit | 12 |
| employee | 5 |
| equipment | 6 |
| test_type | 3 |
| test_parameter | 12 |
| test_record | 12 |
| test_measurement | 18 |
| fault_type | 6 |
| fault_report | 5 |
| fault_analysis | 4 |
| corrective_action | 5 |

## 6. How to Run

1. Install **MySQL Server 8.0** and **MySQL Workbench**.
2. Open MySQL Workbench and connect to your local instance.
3. Create the database:
   ```sql
   CREATE DATABASE Electronic_Component_Testing_System;
   ```
4. Open `sql/ECTS_testing_project.sql` using **File > Open SQL Script**.
5. Press **Ctrl + Shift + Enter** to run the whole script.
6. Refresh the **Schemas** panel to see the tables, views, procedures and function.
7. Check the result:
   ```sql
   USE Electronic_Component_Testing_System;
   SELECT * FROM vw_test_summary;
   ```

The script can be run again at any time. It drops and recreates its own tables, views, procedures and function.

## 7. Sample Queries and Output

| Query | Description | Screenshot |
|---|---|---|
| Q1 | All test results | [View](screenshots/ects.png) |
| Q2 | Failed readings with allowed limits | [View](screenshots/value%20ects.png) |
| Q3 | Open faults | [View](screenshots/fault%20ects.png) |
| Q4 | Fault count by type | [View](screenshots/fault%20name.png) |
| Q5 | Supplier quality ranking | [View](screenshots/supplier%20ects.png) |
| Q6 | Pass rate of each batch | [View](screenshots/batch%20ects.png) |
| Q7 | Tests done by each employee | [View](screenshots/emp%20ects.png) |
| Q8 | Root cause distribution | [View](screenshots/root%20cause%20ects.png) |
| Q9 | Overdue corrective actions | [View](screenshots/action%20ects.png) |
| Q10 | Faults not yet analysed | [View](screenshots/fault%20id%20ects.png) |
| Q11 | Equipment calibration status | [View](screenshots/calib%20status%20ects.png) |
| Q12 | Monthly pass and fail trend | [View](screenshots/data%20format%20ects.png) |
| Procedure | `sp_unit_history` for one unit | [View](screenshots/sp%20history%20ects.png) |

### Trigger validation demo

Invalid data is rejected by the triggers, which shows that the data integrity rules work.

| Attempt | Error returned |
|---|---|
| Test on equipment under maintenance | `Equipment is not available for testing` |
| Fault reported against a passed test | `Fault can be reported only for a FAILED test` |
| Reading for a parameter that belongs to another component | `Parameter does not belong to this component and test type` |

![Trigger error demo](screenshots/trigger%20demo%20ects.png)

## 8. Project Structure

```
ects_project/
|-- README.md
|-- sql/
|   `-- ECTS_testing_project.sql
|-- Diagram/
|   `-- er_diagram.png
`-- screenshots/
    `-- (query output screenshots)
```

## 9. Technologies Used

- MySQL 8.0
- MySQL Workbench
- Git and GitHub

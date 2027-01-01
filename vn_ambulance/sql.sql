-- ============================================
--  Ambulance Job | SQL Install (ESX Legacy)
--  Run only once
-- ============================================

-- Job
INSERT IGNORE INTO `jobs` (`name`, `label`) VALUES
('ambulance', 'EMS');

-- Grades
INSERT IGNORE INTO `job_grades` (`job_name`, `grade`, `name`, `label`, `salary`, `skin_male`, `skin_female`) VALUES
('ambulance', 0, 'recruit', 'Recruit', 300, '{}', '{}'),
('ambulance', 1, 'ems', 'Paramedic', 500, '{}', '{}'),
('ambulance', 2, 'senior', 'Senior Paramedic', 700, '{}', '{}'),
('ambulance', 3, 'chief', 'Chief', 900, '{}', '{}'),
('ambulance', 4, 'boss', 'Boss', 1200, '{}', '{}');

-- Dedicated Society Treasury Table (Independent of addon_account)
CREATE TABLE IF NOT EXISTS `society_ambulance_funds` (
    `name` VARCHAR(50) NOT NULL PRIMARY KEY,
    `money` INT(11) NOT NULL DEFAULT 50000
);

INSERT IGNORE INTO `society_ambulance_funds` (`name`, `money`) VALUES ('society_ambulance', 50000);

-- Society account for addon_account (if present on server)
INSERT IGNORE INTO `addon_account` (`name`, `label`, `shared`) VALUES
('society_ambulance', 'Ambulance', 1);

-- Starting society balance (only if no shared row exists yet)
INSERT INTO `addon_account_data` (`account_name`, `money`, `owner`)
SELECT 'society_ambulance', 50000, NULL
WHERE NOT EXISTS (
    SELECT 1 FROM `addon_account_data`
    WHERE `account_name` = 'society_ambulance' AND `owner` IS NULL
);

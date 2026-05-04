CREATE DATABASE HumanitarianProgramDB;
USE HumanitarianProgramDB;

# jurisdiction_hierarchy table
USE HumanitarianProgramDB;
CREATE TABLE jurisdiction_hierarchy (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE,
    level VARCHAR(20) NOT NULL,
    parent VARCHAR(30),
    CHECK (level IN ('County','Sub-County','Village')),
    FOREIGN KEY (parent) REFERENCES jurisdiction_hierarchy(name)
        ON DELETE CASCADE
);

# village _locations table
USE HumanitarianProgramDB;
CREATE TABLE village_locations (
    village_id INT AUTO_INCREMENT PRIMARY KEY,
    village VARCHAR(30) NOT NULL UNIQUE,
    total_population INT NOT NULL,
    CHECK (total_population >= 0),
    FOREIGN KEY (village) REFERENCES jurisdiction_hierarchy(name)
        ON DELETE CASCADE
);

# beneficiary_partner_data table
USE HumanitarianProgramDB;
CREATE TABLE beneficiary_partner_data (
    partner_id INT AUTO_INCREMENT PRIMARY KEY,
    partner VARCHAR(30) NOT NULL,
    village VARCHAR(30) NOT NULL,
    beneficiaries INT NOT NULL,
    beneficiary_type VARCHAR(30) NOT NULL,
    CHECK (beneficiaries >= 0),
    CHECK (beneficiary_type IN ('Individuals','Households')),
    FOREIGN KEY (village) REFERENCES village_locations(village)
        ON DELETE CASCADE
);

# INSERT DATA
USE HumanitarianProgramDB;
INSERT INTO jurisdiction_hierarchy (name, level, parent) VALUES
('Nairobi','County',NULL),
 ('Kiambu','County',NULL), 
 ('Mombasa','County',NULL),

('Westlands','Sub-County','Nairobi'),
('Kasarani','Sub-County','Nairobi'),
('Lari','Sub-County','Kiambu'),
('Gatundu South','Sub-County','Kiambu'),
('Kisauni','Sub-County','Mombasa'),
('Likoni','Sub-County','Mombasa'),

('Parklands','Village','Westlands'),
('Kangemi','Village','Westlands'),
('Roysambu','Village','Kasarani'),
('Githurai','Village','Kasarani'),
('Kiamwangi','Village','Lari'),
('Lari Town','Village','Lari'),
('Kamwangi','Village','Gatundu South'),
('Kisauni Town','Village','Kisauni'),
('Mtopanga','Village','Kisauni'),
('Likoni Town','Village','Likoni'),
('Shika Adabu','Village','Likoni');

USE HumanitarianProgramDB;
INSERT INTO village_locations (village, total_population) VALUES
('Parklands',15000), 
('Kangemi',18000), 
('Roysambu',13000),
('Githurai',12500), 
('Kiamwangi',12800), 
('Lari Town',9485),
('Kamwangi',5212), 
('Kisauni Town',20500), 
('Mtopanga',15500),
('Likoni Town',12000), 
('Shika Adabu',9000);

USE HumanitarianProgramDB;
INSERT INTO beneficiary_partner_data (partner, village, beneficiaries, beneficiary_type) VALUES
('IRC','Parklands',1450,'Individuals'),
('NRC','Parklands',50,'Households'),
('SCI','Kangemi',1123,'Individuals'),
('IMC','Kangemi',1245,'Individuals'),
('CESVI','Roysambu',5200,'Individuals'),
('IMC','Githurai',70,'Households'),
('IRC','Githurai',2100,'Individuals'),
('SCI','Kiamwangi',1800,'Individuals'),
('IMC','Lari Town',1340,'Individuals'),
('CESVI','Kamwangi',55,'Households'),
('IRC','Kisauni Town',4500,'Individuals'),
('SCI','Kisauni Town',1670,'Individuals'),
('IMC','Mtopanga',1340,'Individuals'),
('CESVI','Likoni Town',4090,'Individuals'),
('IRC','Shika Adabu',2930,'Individuals'),
('SCI','Shika Adabu',5200,'Individuals');

# QUERIES
# Total beneficiaries per partner (accounting for households)
USE HumanitarianProgramDB;
SELECT partner,
       SUM(CASE
           WHEN beneficiary_type = 'Households' THEN beneficiaries * 6
           ELSE beneficiaries
           END) AS total_beneficiaries
FROM beneficiary_partner_data
GROUP BY partner;

# Number of villages served by each partner
USE HumanitarianProgramDB;
SELECT partner, COUNT(DISTINCT village) AS villages_served
FROM beneficiary_partner_data
GROUP BY partner;

# Average beneficiaries per village for each partner (accounting for households)
USE HumanitarianProgramDB;
SELECT partner,
       AVG(CASE
           WHEN beneficiary_type='Households' THEN beneficiaries*6
           ELSE beneficiaries END) AS avg_beneficiaries
FROM beneficiary_partner_data
GROUP BY partner;

# Partners serving more than 5000 beneficiaries (accounting for households)
USE HumanitarianProgramDB;
SELECT partner
FROM beneficiary_partner_data
GROUP BY partner
HAVING SUM(CASE
           WHEN beneficiary_type='Households' THEN beneficiaries*6
           ELSE beneficiaries END) > 5000;

# Villages served by more than one partner
USE HumanitarianProgramDB;
SELECT village, COUNT(DISTINCT partner) AS partner_count
FROM beneficiary_partner_data
GROUP BY village
HAVING COUNT(DISTINCT partner) > 1;

# Calculate coverage for each village
USE HumanitarianProgramDB;
SELECT v.village,
       SUM(CASE
           WHEN b.beneficiary_type='Households' THEN b.beneficiaries*6
           ELSE b.beneficiaries END) AS total_beneficiaries,
       v.total_population,
       ROUND(SUM(CASE
           WHEN b.beneficiary_type='Households' THEN b.beneficiaries*6
           ELSE b.beneficiaries END) / v.total_population, 3) AS coverage
FROM village_locations v
JOIN beneficiary_partner_data b ON v.village = b.village
GROUP BY v.village, v.total_population;

# Villages with coverage above average
USE HumanitarianProgramDB;
SELECT v.village, b.partner
FROM village_locations v
LEFT JOIN beneficiary_partner_data b ON v.village = b.village

UNION

SELECT village, partner
FROM beneficiary_partner_data;

# Villages with above average coverage
USE HumanitarianProgramDB;
SELECT village
FROM (
    SELECT v.village,
           SUM(CASE WHEN b.beneficiary_type='Households'
                    THEN b.beneficiaries*6 ELSE b.beneficiaries END) / v.total_population AS coverage
    FROM village_locations v
    JOIN beneficiary_partner_data b ON v.village=b.village
    GROUP BY v.village, v.total_population
) t
WHERE coverage > (SELECT AVG(coverage) FROM (
    SELECT SUM(CASE WHEN b.beneficiary_type='Households'
                    THEN b.beneficiaries*6 ELSE b.beneficiaries END) / v.total_population AS coverage
    FROM village_locations v
    JOIN beneficiary_partner_data b ON v.village=b.village
    GROUP BY v.village, v.total_population
) x);

# Partners with above average beneficiaries (accounting for households)
USE HumanitarianProgramDB;
SELECT partner
FROM (
    SELECT partner,
           SUM(CASE WHEN beneficiary_type='Households'
                    THEN beneficiaries*6 ELSE beneficiaries END) AS total
    FROM beneficiary_partner_data
    GROUP BY partner
) p
WHERE total > (SELECT AVG(total) FROM (
    SELECT SUM(CASE WHEN beneficiary_type='Households'
                    THEN beneficiaries*6 ELSE beneficiaries END) AS total
    FROM beneficiary_partner_data
    GROUP BY partner
) avgp);

# Districts ranked by coverage (accounting for households)
USE HumanitarianProgramDB;
WITH district_summary AS (
    SELECT j.parent AS county,
           j.name AS district,
           SUM(CASE WHEN b.beneficiary_type='Households'
                    THEN b.beneficiaries*6 ELSE b.beneficiaries END) AS beneficiaries,
           SUM(v.total_population) AS population
    FROM jurisdiction_hierarchy j
    JOIN village_locations v ON j.name=v.village
    JOIN beneficiary_partner_data b ON v.village=b.village
    GROUP BY j.parent, j.name
)
SELECT *,
       RANK() OVER (ORDER BY beneficiaries/population DESC) AS coverage_rank
FROM district_summary;

# Partners ranked by total beneficiaries (accounting for households)
USE HumanitarianProgramDB;
SELECT partner,
       SUM(CASE WHEN beneficiary_type='Households'
                THEN beneficiaries*6 ELSE beneficiaries END) AS total,
       RANK() OVER (ORDER BY SUM(
           CASE WHEN beneficiary_type='Households'
           THEN beneficiaries*6 ELSE beneficiaries END) DESC) AS partner_rank
FROM beneficiary_partner_data
GROUP BY partner;

# Top partner in each district (accounting for households)
USE HumanitarianProgramDB;
WITH ranked_partners AS (
    SELECT j.parent AS district,
           b.partner,
           SUM(CASE WHEN b.beneficiary_type='Households'
                    THEN b.beneficiaries*6 ELSE b.beneficiaries END) AS total,
           ROW_NUMBER() OVER (PARTITION BY j.parent
                              ORDER BY SUM(
                              CASE WHEN b.beneficiary_type='Households'
                                   THEN b.beneficiaries*6 ELSE b.beneficiaries END) DESC) AS rn
    FROM beneficiary_partner_data b
    JOIN jurisdiction_hierarchy j ON b.village=j.name
    GROUP BY j.parent, b.partner
)
SELECT district, partner, total
FROM ranked_partners
WHERE rn=1;

# Create views for district summary and partner summary
USE HumanitarianProgramDB;
CREATE VIEW district_summary AS
SELECT j.parent AS county,
       j.name AS district,
       SUM(CASE WHEN b.beneficiary_type='Households'
                THEN b.beneficiaries*6 ELSE b.beneficiaries END) AS beneficiaries,
       SUM(v.total_population) AS population,
       SUM(CASE WHEN b.beneficiary_type='Households'
                THEN b.beneficiaries*6 ELSE b.beneficiaries END)
       / SUM(v.total_population) AS coverage,
       COUNT(DISTINCT b.partner) AS partners
FROM jurisdiction_hierarchy j
JOIN village_locations v ON j.name=v.village
JOIN beneficiary_partner_data b ON v.village=b.village
GROUP BY j.parent, j.name;

# Create partner summary view
USE HumanitarianProgramDB;
CREATE VIEW partner_summary AS
SELECT partner,
       COUNT(DISTINCT village) AS villages,
       COUNT(DISTINCT j.parent) AS districts,
       SUM(CASE WHEN beneficiary_type='Households'
                THEN beneficiaries*6 ELSE beneficiaries END) AS beneficiaries
FROM beneficiary_partner_data b
JOIN jurisdiction_hierarchy j ON b.village=j.name
GROUP BY partner;

# Triggers and Stored Procedures
USE HumanitarianProgramDB;

DELIMITER $$

CREATE TRIGGER prevent_negative_beneficiaries
BEFORE INSERT ON beneficiary_partner_data
FOR EACH ROW
BEGIN
   IF NEW.beneficiaries < 0 THEN
      SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Beneficiaries cannot be negative';
   END IF;
END$$

DELIMITER ;

# Create an audit log table and trigger to log inserts into beneficiary_partner_data
USE HumanitarianProgramDB;
CREATE TABLE audit_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    message VARCHAR(255),
    log_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TRIGGER log_insert_beneficiary
AFTER INSERT ON beneficiary_partner_data
FOR EACH ROW
INSERT INTO audit_log(message)
VALUES (CONCAT('Inserted record for partner ', NEW.partner));

# Stored procedure to get partner report
USE HumanitarianProgramDB;

DELIMITER $$

CREATE PROCEDURE GetPartnerReport(IN p_name VARCHAR(30))
BEGIN
    SELECT * 
    FROM partner_summary 
    WHERE partner = p_name;
END$$

DELIMITER ;

# Stored procedure to get district impact report
USE HumanitarianProgramDB;

DELIMITER $$

CREATE PROCEDURE GetDistrictImpact(IN d_name VARCHAR(30))
BEGIN
    SELECT *
    FROM district_summary
    WHERE district = d_name;
END$$

DELIMITER ;

# Example query using the district_summary view
USE HumanitarianProgramDB;
SELECT district, beneficiaries
FROM district_summary
WHERE beneficiaries > 10000;


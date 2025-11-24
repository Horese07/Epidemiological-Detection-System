-- =====================================================
-- ÉPIDÉMIE ET ALERTES - SCHÉMA SQL (Azure SQL compatible)
-- =====================================================

-- =====================================================
-- 1. TABLES PRINCIPALES
-- =====================================================

-- 1.1 Table des cas confirmés d'épidémie
CREATE TABLE dbo.epidemic_cases (
    case_id         BIGINT IDENTITY(1,1) PRIMARY KEY,
    from_hash       CHAR(64) NOT NULL,                   -- hash du bracelet infecté
    disease_name    NVARCHAR(100) NOT NULL,              -- nom de la maladie
    confirmed_at    DATETIME2 DEFAULT GETDATE(),
    severity        VARCHAR(20) DEFAULT 'mild',          -- mild, moderate, severe
    is_active       BIT DEFAULT 1,
    notes           NVARCHAR(500),
    INDEX IX_epidemic_hash (from_hash, confirmed_at),
    INDEX IX_epidemic_disease (disease_name)
);

-- 1.2 Table des alertes de contact
CREATE TABLE dbo.contact_alerts (
    alert_id        BIGINT IDENTITY(1,1) PRIMARY KEY,
    case_id         BIGINT NOT NULL,
    real_contact_id BIGINT NOT NULL,                     -- lien à Real_contacts
    from_hash       CHAR(64) NOT NULL,                   -- personne infectée
    to_hash         CHAR(64) NOT NULL,                   -- contact exposé
    disease_name    NVARCHAR(100) NOT NULL,
    severity        VARCHAR(20) DEFAULT 'mild',
    exposure_risk   VARCHAR(20) DEFAULT 'medium',        -- low, medium, high
    alert_status    VARCHAR(20) DEFAULT 'pending',       -- pending, notified, acknowledged, doctor_visited, cleared
    
    -- Détails du contact
    contact_start_time  DATETIME2 NOT NULL,
    contact_end_time    DATETIME2 NOT NULL,
    contact_duration_min INT,
    avg_distance_m      REAL,
    min_distance_m      REAL,
    max_distance_m      REAL,
    contact_zone_id     INT,
    ping_count          INT,
    
    -- Timelines
    created_at          DATETIME2 DEFAULT GETDATE(),
    notified_at         DATETIME2 NULL,
    acknowledged_at     DATETIME2 NULL,
    doctor_visited      BIT DEFAULT 0,
    doctor_visit_date   DATETIME2 NULL,
    cleared_date        DATETIME2 NULL,
    
    -- Contraintes FK
    FOREIGN KEY (case_id) REFERENCES dbo.epidemic_cases(case_id),
    FOREIGN KEY (contact_zone_id) REFERENCES dbo.zones(zone_id),
    
    -- Index
    INDEX IX_alerts_to_hash (to_hash, alert_status),
    INDEX IX_alerts_case (case_id),
    INDEX IX_alerts_status (alert_status, created_at),
    INDEX IX_alerts_risk (exposure_risk),
    INDEX IX_alerts_doctor (doctor_visited)
);

-- 1.3 Table de historique d'alertes (audit)
CREATE TABLE dbo.alert_history (
    history_id      BIGINT IDENTITY(1,1) PRIMARY KEY,
    alert_id        BIGINT NOT NULL,
    status_from     VARCHAR(20),
    status_to       VARCHAR(20),
    changed_at      DATETIME2 DEFAULT GETDATE(),
    reason          NVARCHAR(500),
    
    FOREIGN KEY (alert_id) REFERENCES dbo.contact_alerts(alert_id),
    INDEX IX_history_alert (alert_id),
    INDEX IX_history_date (changed_at)
);

-- 1.4 Table des personnes suivies (contact tracing)
CREATE TABLE dbo.tracked_persons (
    tracked_id      BIGINT IDENTITY(1,1) PRIMARY KEY,
    to_hash         CHAR(64) NOT NULL UNIQUE,
    first_alert_date DATETIME2,
    last_alert_date DATETIME2,
    total_exposures INT DEFAULT 0,
    highest_risk    VARCHAR(20),                         -- low, medium, high
    is_symptomatic  BIT DEFAULT 0,
    doctor_visited_count INT DEFAULT 0,
    
    INDEX IX_tracked_hash (to_hash),
    INDEX IX_tracked_risk (highest_risk)
);

-- =====================================================
-- 2. TRIGGERS POUR AUDIT ET STATISTIQUES
-- =====================================================

-- Trigger : enregistrer les changements de statut d'alerte
CREATE TRIGGER TR_alert_status_change
ON dbo.contact_alerts
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    INSERT INTO dbo.alert_history (alert_id, status_from, status_to, reason)
    SELECT 
        inserted.alert_id,
        deleted.alert_status,
        inserted.alert_status,
        CASE 
            WHEN inserted.alert_status = 'notified' THEN 'Notification envoyée'
            WHEN inserted.alert_status = 'acknowledged' THEN 'Alerte reconnue par le contact'
            WHEN inserted.alert_status = 'doctor_visited' THEN 'Visite médicale confirmée'
            WHEN inserted.alert_status = 'cleared' THEN 'Alerte levée'
            ELSE 'Status change'
        END
    FROM inserted
    INNER JOIN deleted ON inserted.alert_id = deleted.alert_id
    WHERE inserted.alert_status <> deleted.alert_status;
END;

-- =====================================================
-- 3. VUES POUR ANALYTICS
-- =====================================================

-- Vue : alertes actives par statut
CREATE VIEW vw_active_alerts AS
SELECT 
    alert_id,
    case_id,
    from_hash,
    to_hash,
    disease_name,
    exposure_risk,
    alert_status,
    contact_duration_min,
    avg_distance_m,
    created_at,
    notified_at,
    acknowledged_at,
    doctor_visit_date
FROM dbo.contact_alerts
WHERE alert_status IN ('pending', 'notified', 'acknowledged');

-- Vue : statistiques par maladie
CREATE VIEW vw_epidemic_stats AS
SELECT 
    ec.disease_name,
    COUNT(DISTINCT ec.case_id) as case_count,
    COUNT(DISTINCT ca.alert_id) as alert_count,
    COUNT(DISTINCT ca.to_hash) as exposed_persons,
    SUM(CASE WHEN ca.doctor_visited = 1 THEN 1 ELSE 0 END) as doctor_visits,
    AVG(ca.contact_duration_min) as avg_contact_duration,
    MAX(ec.confirmed_at) as last_case
FROM dbo.epidemic_cases ec
LEFT JOIN dbo.contact_alerts ca ON ec.case_id = ca.case_id
GROUP BY ec.disease_name;

-- Vue : contacts à risque élevé
CREATE VIEW vw_high_risk_contacts AS
SELECT 
    ca.alert_id,
    ca.to_hash,
    ca.disease_name,
    ca.exposure_risk,
    ca.contact_duration_min,
    ca.min_distance_m,
    ca.alert_status,
    ca.doctor_visited,
    ca.created_at
FROM dbo.contact_alerts ca
WHERE ca.exposure_risk = 'high'
AND ca.alert_status <> 'cleared'
ORDER BY ca.created_at DESC;

-- =====================================================
-- 4. PROCÉDURES STOCKÉES
-- =====================================================

-- Procédure : mettre à jour le suivi des personnes exposées
CREATE PROCEDURE sp_update_tracked_person
    @to_hash CHAR(64),
    @disease_name NVARCHAR(100),
    @exposure_risk VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    
    IF EXISTS (SELECT 1 FROM dbo.tracked_persons WHERE to_hash = @to_hash)
    BEGIN
        UPDATE dbo.tracked_persons
        SET 
            last_alert_date = GETDATE(),
            total_exposures = total_exposures + 1,
            highest_risk = CASE 
                WHEN @exposure_risk = 'high' THEN 'high'
                WHEN @exposure_risk = 'medium' AND highest_risk <> 'high' THEN 'medium'
                ELSE highest_risk
            END
        WHERE to_hash = @to_hash;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.tracked_persons (to_hash, first_alert_date, last_alert_date, total_exposures, highest_risk)
        VALUES (@to_hash, GETDATE(), GETDATE(), 1, @exposure_risk);
    END
END;

-- Procédure : confirmer une visite médicale
CREATE PROCEDURE sp_confirm_doctor_visit
    @alert_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    
    UPDATE dbo.contact_alerts
    SET 
        doctor_visited = 1,
        doctor_visit_date = GETDATE(),
        alert_status = 'doctor_visited'
    WHERE alert_id = @alert_id;
    
    -- Mettre à jour les stats de la personne
    DECLARE @to_hash CHAR(64);
    SELECT @to_hash = to_hash FROM dbo.contact_alerts WHERE alert_id = @alert_id;
    
    UPDATE dbo.tracked_persons
    SET doctor_visited_count = doctor_visited_count + 1
    WHERE to_hash = @to_hash;
END;

-- =====================================================
-- 5. DONNÉES DE BASE
-- =====================================================

-- Insérer quelques cas de test
INSERT INTO dbo.epidemic_cases (from_hash, disease_name, severity, notes)
VALUES 
    ('60f3352d4c255578bbd7520b174c9caea1d0443067f95f475271148fba964626', 'COVID-19', 'moderate', 'Confirmed case'),
    ('a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0', 'Influenza', 'mild', 'Respiratory symptoms');

PRINT 'Tables épidémie créées avec succès.';

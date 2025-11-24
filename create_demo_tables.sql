-- =====================================================
--  CRÉATION DES TABLES SUPPLÉMENTAIRES POUR L'ADMIN
-- =====================================================

SET search_path TO esp32, public;

-- =====================================================
--  TABLE: patients_positifs
-- =====================================================
CREATE TABLE IF NOT EXISTS patients_positifs (
    patient_id SERIAL PRIMARY KEY,
    uuid_bracelet TEXT NOT NULL UNIQUE, -- UUID du bracelet (from_hash)
    date_detection TIMESTAMPTZ DEFAULT now(),
    date_test_positif TIMESTAMPTZ,
    maladie TEXT DEFAULT 'COVID-19',
    statut TEXT DEFAULT 'actif', -- actif, guéri, décédé
    notes TEXT,
    admin_id TEXT, -- ID de l'admin qui a déclaré le cas
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_patients_positifs_uuid ON patients_positifs (uuid_bracelet);
CREATE INDEX idx_patients_positifs_date ON patients_positifs (date_detection DESC);
CREATE INDEX idx_patients_positifs_statut ON patients_positifs (statut);

-- =====================================================
--  TABLE: contacts_risque
-- =====================================================
CREATE TABLE IF NOT EXISTS contacts_risque (
    risque_id SERIAL PRIMARY KEY,
    uuid_bracelet TEXT NOT NULL, -- UUID du bracelet à risque
    patient_source_uuid TEXT NOT NULL, -- UUID du patient positif source
    niveau_risque TEXT NOT NULL, -- faible, moyen, élevé, critique
    score_risque INTEGER DEFAULT 0, -- Score de 0 à 100
    date_contact TIMESTAMPTZ, -- Date du dernier contact
    duree_contact_minutes REAL, -- Durée totale du contact
    distance_moyenne REAL, -- Distance moyenne en mètres
    zone_id INTEGER REFERENCES zones(zone_id),
    statut TEXT DEFAULT 'en_attente', -- en_attente, notifié, testé, négatif, positif
    date_notification TIMESTAMPTZ,
    date_test TIMESTAMPTZ,
    resultat_test TEXT, -- négatif, positif, en_attente
    admin_id TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_contacts_risque_uuid ON contacts_risque (uuid_bracelet);
CREATE INDEX idx_contacts_risque_niveau ON contacts_risque (niveau_risque);
CREATE INDEX idx_contacts_risque_statut ON contacts_risque (statut);
CREATE INDEX idx_contacts_risque_patient ON contacts_risque (patient_source_uuid);

-- =====================================================
--  TABLE: alertes
-- =====================================================
CREATE TABLE IF NOT EXISTS alertes (
    alerte_id SERIAL PRIMARY KEY,
    titre TEXT NOT NULL,
    message TEXT NOT NULL,
    type_alerte TEXT NOT NULL, -- contact, zone, general, urgence
    niveau_urgence TEXT DEFAULT 'modere', -- faible, modere, eleve, critique
    maladie TEXT DEFAULT 'COVID-19',
    zone_id INTEGER REFERENCES zones(zone_id), -- NULL si alerte générale
    uuid_cible TEXT, -- UUID spécifique ou NULL pour tous
    date_debut TIMESTAMPTZ DEFAULT now(),
    date_fin TIMESTAMPTZ,
    statut TEXT DEFAULT 'active', -- active, expiree, annulee
    admin_id TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_alertes_statut ON alertes (statut);
CREATE INDEX idx_alertes_type ON alertes (type_alerte);
CREATE INDEX idx_alertes_zone ON alertes (zone_id);
CREATE INDEX idx_alertes_date ON alertes (date_debut DESC);

-- =====================================================
--  TABLE: notifications
-- =====================================================
CREATE TABLE IF NOT EXISTS notifications (
    notification_id SERIAL PRIMARY KEY,
    uuid_bracelet TEXT NOT NULL, -- Destinataire
    type_notification TEXT NOT NULL, -- alerte, contact, conseil, rappel
    titre TEXT NOT NULL,
    message TEXT NOT NULL,
    lu BOOLEAN DEFAULT FALSE,
    date_envoi TIMESTAMPTZ DEFAULT now(),
    date_lecture TIMESTAMPTZ,
    alerte_id INTEGER REFERENCES alertes(alerte_id),
    contact_risque_id INTEGER REFERENCES contacts_risque(risque_id),
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_notifications_uuid ON notifications (uuid_bracelet);
CREATE INDEX idx_notifications_lu ON notifications (lu);
CREATE INDEX idx_notifications_date ON notifications (date_envoi DESC);

-- =====================================================
--  TABLE: conseils_periodiques
-- =====================================================
CREATE TABLE IF NOT EXISTS conseils_periodiques (
    conseil_id SERIAL PRIMARY KEY,
    titre TEXT NOT NULL,
    contenu TEXT NOT NULL,
    categorie TEXT NOT NULL, -- prevention, symptomes, traitement, general
    frequence TEXT DEFAULT 'quotidien', -- quotidien, hebdomadaire, mensuel
    priorite INTEGER DEFAULT 5, -- 1-10
    date_debut TIMESTAMPTZ DEFAULT now(),
    date_fin TIMESTAMPTZ,
    actif BOOLEAN DEFAULT TRUE,
    admin_id TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_conseils_actif ON conseils_periodiques (actif);
CREATE INDEX idx_conseils_categorie ON conseils_periodiques (categorie);
CREATE INDEX idx_conseils_frequence ON conseils_periodiques (frequence);

-- =====================================================
--  TABLE: statistiques_journalieres
-- =====================================================
CREATE TABLE IF NOT EXISTS statistiques_journalieres (
    stat_id SERIAL PRIMARY KEY,
    date_stat DATE NOT NULL UNIQUE,
    total_cas_positifs INTEGER DEFAULT 0,
    nouveaux_cas INTEGER DEFAULT 0,
    cas_gueris INTEGER DEFAULT 0,
    cas_actifs INTEGER DEFAULT 0,
    contacts_identifies INTEGER DEFAULT 0,
    contacts_notifies INTEGER DEFAULT 0,
    contacts_testes INTEGER DEFAULT 0,
    zones_affectees INTEGER DEFAULT 0,
    alertes_actives INTEGER DEFAULT 0,
    notifications_envoyees INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX idx_stats_date ON statistiques_journalieres (date_stat DESC);

-- =====================================================
--  COMMENTAIRES
-- =====================================================
COMMENT ON TABLE patients_positifs IS 'Liste des patients testés positifs';
COMMENT ON TABLE contacts_risque IS 'Contacts à risque identifiés avec niveau de risque';
COMMENT ON TABLE alertes IS 'Alertes créées par les admins';
COMMENT ON TABLE notifications IS 'Notifications envoyées aux utilisateurs';
COMMENT ON TABLE conseils_periodiques IS 'Conseils de santé périodiques';
COMMENT ON TABLE statistiques_journalieres IS 'Statistiques quotidiennes du système';


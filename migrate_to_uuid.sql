-- =====================================================
--  MIGRATION : MACADDR → UUID (Bracelet)
-- =====================================================
-- Ce script modifie le schéma pour utiliser des UUID
-- au lieu d'adresses MAC pour les bracelets

SET search_path TO esp32, public;

-- =====================================================
--  1. MODIFIER LA TABLE contacts
-- =====================================================

-- Ajouter les nouvelles colonnes UUID
ALTER TABLE contacts 
ADD COLUMN IF NOT EXISTS uuid_from TEXT,
ADD COLUMN IF NOT EXISTS uuid_to TEXT;

-- Migrer les données MAC vers UUID (si des données existent)
-- Convertir MAC (XX:XX:XX:XX:XX:XX) en UUID (hash de 64 caractères)
-- Pour l'instant, on garde les deux colonnes pour la transition
UPDATE contacts 
SET uuid_from = REPLACE(mac_from::TEXT, ':', '')
WHERE mac_from IS NOT NULL AND uuid_from IS NULL;

UPDATE contacts 
SET uuid_to = REPLACE(mac_to::TEXT, ':', '')
WHERE mac_to IS NOT NULL AND uuid_to IS NULL;

-- Créer des index sur les nouvelles colonnes UUID
CREATE INDEX IF NOT EXISTS idx_contacts_uuid_from ON contacts (uuid_from);
CREATE INDEX IF NOT EXISTS idx_contacts_uuid_to ON contacts (uuid_to);
CREATE INDEX IF NOT EXISTS idx_contacts_uuid_from_ts ON contacts (uuid_from, ts DESC);

-- =====================================================
--  2. MODIFIER LA TABLE zones (optionnel)
-- =====================================================

-- Les zones peuvent garder leur MAC pour l'identification matérielle
-- Mais on peut aussi ajouter un UUID si nécessaire
-- ALTER TABLE zones ADD COLUMN IF NOT EXISTS uuid TEXT;

-- =====================================================
--  3. COMMENTAIRES
-- =====================================================

COMMENT ON COLUMN contacts.uuid_from IS 'UUID du bracelet source (correspond au from_hash du QR code)';
COMMENT ON COLUMN contacts.uuid_to IS 'UUID du bracelet destination (correspond au to_hash du QR code)';

-- =====================================================
--  NOTE: Les colonnes mac_from et mac_to sont conservées
--  pour compatibilité, mais uuid_from et uuid_to seront
--  utilisées par défaut dans le code
-- =====================================================


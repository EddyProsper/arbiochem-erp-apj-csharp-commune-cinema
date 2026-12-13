-- Migration additive : les anciens paiements n'ont pas de date fiable.
-- Ne pas leur attribuer artificiellement la date de cette migration.
DECLARE
    nombre_colonnes NUMBER;
BEGIN
    SELECT COUNT(*) INTO nombre_colonnes
    FROM USER_TAB_COLUMNS
    WHERE TABLE_NAME = 'LIAISONPAIEMENT' AND COLUMN_NAME = 'DATY';
    IF nombre_colonnes = 0 THEN
        EXECUTE IMMEDIATE 'ALTER TABLE LIAISONPAIEMENT ADD (DATY DATE)';
    END IF;
END;
/

COMMENT ON COLUMN LIAISONPAIEMENT.DATY IS
    'Date de la nouvelle imputation ou du nouveau remboursement; NULL pour les anciennes lignes non datées';

-- Références techniques minimales nécessaires aux lignes de facture ERP.
whenever sqlerror exit failure rollback
merge into AS_INGREDIENTS p using (select 'COM_ACTE' id from dual) s on (p.id=s.id)
when not matched then insert(id,libelle,actif,isvente)
values('COM_ACTE','Acte administratif communal',1,1);
merge into AS_INGREDIENTS p using (select 'COM_HETRA' id from dual) s on (p.id=s.id)
when not matched then insert(id,libelle,actif,isvente)
values('COM_HETRA','Impôt annuel sur logement - démonstration',1,1);
commit;

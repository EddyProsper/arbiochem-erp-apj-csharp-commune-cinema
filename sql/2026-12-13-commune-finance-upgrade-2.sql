-- Uniquement pour la base de travail déjà migrée avant ces deux colonnes.
whenever sqlerror exit failure rollback
alter table COM_PERSONNE add IDCLIENT varchar2(40) unique references CLIENT(ID);
alter table COM_PAIEMENT add TOKEN_OPERATION varchar2(64) unique;
alter table COM_PAIEMENT modify TOKEN_OPERATION not null;
commit;

-- À appliquer uniquement si le schéma communal initial a été créé avant ces liens.
whenever sqlerror exit failure rollback
alter table COM_DEMANDE_ACTE add IDCOMMUNE varchar2(40) references COM_COMMUNE(ID);
alter table COM_DEMANDE_ACTE add constraint FK_COM_DEM_VENTE foreign key(IDVENTE) references VENTE(ID);
alter table COM_IMPOSITION add IDVENTE varchar2(40) unique references VENTE(ID);
alter table COM_PAIEMENT add constraint FK_COM_PAY_MVT foreign key(IDMVTCAISSE) references MOUVEMENTCAISSE(ID);
alter table COM_DEMANDE_ACTE modify IDCOMMUNE not null;
alter table COM_PERSONNE add IDCLIENT varchar2(40) unique references CLIENT(ID);
alter table COM_PAIEMENT add TOKEN_OPERATION varchar2(64) unique;
alter table COM_PAIEMENT modify TOKEN_OPERATION not null;
commit;

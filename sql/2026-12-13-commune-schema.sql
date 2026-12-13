-- Module communal académique : objets préfixés COM_ pour ne pas toucher aux tables ERP.
whenever sqlerror exit failure rollback

create table COM_COMMUNE (
  ID varchar2(40) primary key, NOM varchar2(150) not null,
  DESCRIPTION varchar2(1000), INFORMATIONS varchar2(1000), ETAT number(2) default 1 not null
);
create table COM_FOKONTANY (
  ID varchar2(40) primary key, IDCOMMUNE varchar2(40) not null references COM_COMMUNE(ID),
  NOM varchar2(150) not null, ETAT number(2) default 1 not null,
  constraint UQ_COM_FOK_NOM unique(IDCOMMUNE,NOM)
);
create table COM_PERSONNE (
  ID varchar2(40) primary key, NOM varchar2(150) not null, PRENOM varchar2(150),
  SEXE char(1) not null check(SEXE in ('M','F')),
  DATE_NAISSANCE date, LIEU_NAISSANCE varchar2(200), CIN varchar2(30),
  SITUATION varchar2(30) default 'CELIBATAIRE' not null,
  DATE_DECES date, CONTACT varchar2(200), ETAT number(2) default 1 not null,
  IDCLIENT varchar2(40) unique references CLIENT(ID),
  constraint UQ_COM_PERSONNE_CIN unique(CIN),
  constraint CK_COM_PERSONNE_DATES check(DATE_DECES is null or DATE_NAISSANCE is null or DATE_DECES>=DATE_NAISSANCE)
);
create table COM_LOGEMENT (
  ID varchar2(40) primary key, REFERENCE varchar2(80) not null,
  IDFOKONTANY varchar2(40) not null references COM_FOKONTANY(ID),
  ADRESSE varchar2(300), IDPROPRIETAIRE varchar2(40) references COM_PERSONNE(ID),
  LATITUDE number(10,7), LONGITUDE number(10,7), DESCRIPTION varchar2(1000),
  ETAT number(2) default 1 not null,
  constraint UQ_COM_LOGEMENT_REF unique(IDFOKONTANY,REFERENCE),
  constraint CK_COM_LAT check(LATITUDE between -90 and 90),
  constraint CK_COM_LON check(LONGITUDE between -180 and 180)
);
create table COM_RESIDENCE (
  ID varchar2(40) primary key, IDPERSONNE varchar2(40) not null references COM_PERSONNE(ID),
  IDLOGEMENT varchar2(40) not null references COM_LOGEMENT(ID),
  DATE_ENTREE date not null, DATE_SORTIE date,
  MOTIF varchar2(500), PRINCIPALE number(1) default 1 not null check(PRINCIPALE in (0,1)),
  constraint CK_COM_RES_DATES check(DATE_SORTIE is null or DATE_SORTIE>=DATE_ENTREE)
);
create unique index UQ_COM_RES_ACTIVE on COM_RESIDENCE
  (case when DATE_SORTIE is null and PRINCIPALE=1 then IDPERSONNE end);
create index IX_COM_RES_LOG_DATES on COM_RESIDENCE(IDLOGEMENT,DATE_ENTREE,DATE_SORTIE);
create table COM_DEPLACEMENT (
  ID varchar2(40) primary key, IDPERSONNE varchar2(40) not null references COM_PERSONNE(ID),
  ANCIEN_LOGEMENT varchar2(40) references COM_LOGEMENT(ID),
  NOUVEAU_LOGEMENT varchar2(40) references COM_LOGEMENT(ID),
  COMMUNE_ORIGINE varchar2(150), COMMUNE_DESTINATION varchar2(150),
  DATE_EFFECTIVE date not null, MOTIF varchar2(500)
);
create index IX_COM_DEP_PERSONNE on COM_DEPLACEMENT(IDPERSONNE,DATE_EFFECTIVE);
create table COM_FILIATION (
  ID varchar2(40) primary key, IDENFANT varchar2(40) not null references COM_PERSONNE(ID),
  IDPARENT varchar2(40) not null references COM_PERSONNE(ID),
  TYPE_PARENT varchar2(10) not null check(TYPE_PARENT in ('PERE','MERE')),
  constraint UQ_COM_FILIATION unique(IDENFANT,TYPE_PARENT),
  constraint CK_COM_FILIATION_SELF check(IDENFANT<>IDPARENT)
);
create table COM_MARIAGE (
  ID varchar2(40) primary key, IDPERSONNE1 varchar2(40) not null references COM_PERSONNE(ID),
  IDPERSONNE2 varchar2(40) not null references COM_PERSONNE(ID),
  DATE_MARIAGE date not null, LIEU varchar2(200) not null,
  COMMUNE_CELEBRATION varchar2(150), REF_ACTE varchar2(100),
  LOCAL number(1) not null check(LOCAL in (0,1)),
  DATE_DIVORCE date, REF_DIVORCE varchar2(100),
  constraint CK_COM_MAR_PERSONNES check(IDPERSONNE1<>IDPERSONNE2),
  constraint CK_COM_MAR_DATES check(DATE_DIVORCE is null or DATE_DIVORCE>=DATE_MARIAGE)
);
create table COM_DECL_NAISSANCE (
  ID varchar2(40) primary key, NOM varchar2(150) not null, PRENOM varchar2(150),
  SEXE char(1) not null check(SEXE in ('M','F')),
  DATE_PREVUE date, IDPERE varchar2(40) references COM_PERSONNE(ID),
  IDMERE varchar2(40) references COM_PERSONNE(ID),
  IDLOGEMENT varchar2(40) references COM_LOGEMENT(ID),
  STATUT varchar2(20) default 'PREPAREE' not null check(STATUT in ('PREPAREE','CONFIRMEE','ANNULEE')),
  IDENFANT varchar2(40) references COM_PERSONNE(ID)
);
create table COM_NAISSANCE (
  ID varchar2(40) primary key, IDDECLARATION varchar2(40) not null unique references COM_DECL_NAISSANCE(ID),
  IDENFANT varchar2(40) not null unique references COM_PERSONNE(ID),
  DATE_NAISSANCE date not null, LIEU varchar2(200) not null, REF_ACTE varchar2(100) not null unique
);
create table COM_DECES (
  ID varchar2(40) primary key, IDPERSONNE varchar2(40) not null unique references COM_PERSONNE(ID),
  DATE_DECES date not null, LIEU varchar2(200) not null, REF_ACTE varchar2(100) not null unique
);
create table COM_TYPE_ACTE (
  ID varchar2(40) primary key, DESIGNATION varchar2(150) not null unique,
  DESCRIPTION varchar2(500), TARIF number(15,2) default 0 not null check(TARIF>=0),
  ACTIF number(1) default 1 not null check(ACTIF in (0,1))
);
create table COM_DEMANDE_ACTE (
  ID varchar2(40) primary key, IDCOMMUNE varchar2(40) not null references COM_COMMUNE(ID),
  IDTYPE varchar2(40) not null references COM_TYPE_ACTE(ID),
  IDDEMANDEUR varchar2(40) not null references COM_PERSONNE(ID),
  IDCONCERNE varchar2(40) not null references COM_PERSONNE(ID),
  REFEVENEMENT varchar2(100), DATE_DEMANDE date not null,
  EXEMPLAIRES number(5) not null check(EXEMPLAIRES>0),
  TARIF_UNITAIRE number(15,2) not null check(TARIF_UNITAIRE>=0),
  MONTANT number(15,2) not null check(MONTANT>=0),
  STATUT varchar2(20) default 'DEMANDEE' not null
    check(STATUT in ('DEMANDEE','VALIDEE','PAYEE','DELIVREE','ANNULEE')),
  IDVENTE varchar2(40) references VENTE(ID), DATE_DELIVRANCE date, JUSTIFICATIF varchar2(200),
  TYPE_CIN varchar2(50), REMARQUE varchar2(500),
  constraint UQ_COM_DEMANDE_VENTE unique(IDVENTE)
);
create table COM_IMPOSITION (
  ID varchar2(40) primary key, IDLOGEMENT varchar2(40) not null references COM_LOGEMENT(ID),
  IDREDEVABLE varchar2(40) not null references COM_PERSONNE(ID),
  ANNEE number(4) not null check(ANNEE between 2000 and 2200),
  MONTANT number(15,2) not null check(MONTANT>=0),
  STATUT varchar2(20) default 'DUE' not null check(STATUT in ('DUE','PAYEE','ANNULEE')),
  IDVENTE varchar2(40) unique references VENTE(ID),
  constraint UQ_COM_IMPOSITION_AN unique(IDLOGEMENT,ANNEE)
);
create table COM_PAIEMENT (
  ID varchar2(40) primary key, IDDEMANDE varchar2(40) references COM_DEMANDE_ACTE(ID),
  IDIMPOSITION varchar2(40) references COM_IMPOSITION(ID),
  IDMVTCAISSE varchar2(40) unique references MOUVEMENTCAISSE(ID), DATE_PAIEMENT date not null,
  MONTANT number(15,2) not null check(MONTANT>0),
  TOKEN_OPERATION varchar2(64) not null unique,
  constraint CK_COM_PAIEMENT_CIBLE check(
    (IDDEMANDE is not null and IDIMPOSITION is null) or
    (IDDEMANDE is null and IDIMPOSITION is not null))
);
create index IX_COM_PAIEMENT_DATE on COM_PAIEMENT(DATE_PAIEMENT);
commit;

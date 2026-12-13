set define off
set serveroutput on
whenever sqlerror exit failure rollback

declare
  procedure ddl(p_sql clob) is
  begin
    execute immediate p_sql;
  exception
    when others then
      if sqlcode not in (-955, -2260, -2275) then raise; end if;
  end;
begin
  ddl('create table CINEMA_FILM (
    ID varchar2(30) primary key,
    TITRE varchar2(200) not null,
    DUREE_MINUTES number(5) not null check (DUREE_MINUTES > 0),
    DESCRIPTION varchar2(1000),
    ETAT number(2) default 1 not null,
    constraint UK_CINEMA_FILM_TITRE unique (TITRE))');

  ddl('create table CINEMA_SALLE (
    ID varchar2(30) primary key,
    NOM varchar2(120) not null,
    ETAT number(2) default 1 not null,
    constraint UK_CINEMA_SALLE_NOM unique (NOM))');

  ddl('create table CINEMA_RANGEE (
    ID varchar2(30) primary key,
    IDSALLE varchar2(30) not null,
    CODE varchar2(10) not null,
    ORDRE_AFFICHAGE number(5) not null,
    ETAT number(2) default 1 not null,
    constraint FK_CIN_RANGEE_SALLE foreign key (IDSALLE) references CINEMA_SALLE(ID),
    constraint UK_CIN_RANGEE_CODE unique (IDSALLE, CODE))');

  ddl('create table CINEMA_PLACE (
    ID varchar2(30) primary key,
    IDRANGEE varchar2(30) not null,
    NUMERO number(5) not null,
    CODE varchar2(20) not null,
    ETAT number(2) default 1 not null,
    constraint FK_CIN_PLACE_RANGEE foreign key (IDRANGEE) references CINEMA_RANGEE(ID),
    constraint UK_CIN_PLACE_NUM unique (IDRANGEE, NUMERO),
    constraint UK_CIN_PLACE_CODE unique (IDRANGEE, CODE))');

  ddl('create table CINEMA_SEANCE (
    ID varchar2(30) primary key,
    IDFILM varchar2(30) not null,
    IDSALLE varchar2(30) not null,
    DATE_DEBUT timestamp not null,
    DATE_FIN timestamp not null,
    STATUT varchar2(20) default ''PROGRAMMEE'' not null,
    ETAT number(2) default 1 not null,
    constraint FK_CIN_SEANCE_FILM foreign key (IDFILM) references CINEMA_FILM(ID),
    constraint FK_CIN_SEANCE_SALLE foreign key (IDSALLE) references CINEMA_SALLE(ID),
    constraint CK_CIN_SEANCE_DATES check (DATE_FIN > DATE_DEBUT),
    constraint CK_CIN_SEANCE_STATUT check (STATUT in (''PROGRAMMEE'',''ANNULEE'',''TERMINEE'')))');

  ddl('create table CINEMA_TARIF (
    ID varchar2(30) primary key,
    IDFILM varchar2(30) not null,
    IDRANGEE varchar2(30) not null,
    PRIX number(18,2) not null check (PRIX >= 0),
    ETAT number(2) default 1 not null,
    constraint FK_CIN_TARIF_FILM foreign key (IDFILM) references CINEMA_FILM(ID),
    constraint FK_CIN_TARIF_RANGEE foreign key (IDRANGEE) references CINEMA_RANGEE(ID),
    constraint UK_CIN_TARIF unique (IDFILM, IDRANGEE))');

  ddl('create table CINEMA_RESERVATION (
    ID varchar2(30) primary key,
    IDSEANCE varchar2(30) not null,
    IDCLIENT varchar2(255) not null,
    DATE_RESERVATION timestamp default systimestamp not null,
    STATUT varchar2(20) default ''ACTIVE'' not null,
    TOKEN_OPERATION varchar2(80) not null,
    CREE_PAR varchar2(100),
    constraint FK_CIN_RES_SEANCE foreign key (IDSEANCE) references CINEMA_SEANCE(ID),
    constraint FK_CIN_RES_CLIENT foreign key (IDCLIENT) references CLIENT(ID),
    constraint UK_CIN_RES_TOKEN unique (TOKEN_OPERATION),
    constraint CK_CIN_RES_STATUT check (STATUT in (''ACTIVE'',''ANNULEE'',''CONVERTIE'')))');

  ddl('create table CINEMA_ACHAT (
    ID varchar2(30) primary key,
    IDSEANCE varchar2(30) not null,
    IDCLIENT varchar2(255) not null,
    IDVENTE varchar2(255),
    DATE_ACHAT timestamp default systimestamp not null,
    MONTANT number(18,2) not null,
    STATUT varchar2(20) default ''EN_COURS'' not null,
    TOKEN_OPERATION varchar2(80) not null,
    CREE_PAR varchar2(100),
    constraint FK_CIN_ACHAT_SEANCE foreign key (IDSEANCE) references CINEMA_SEANCE(ID),
    constraint FK_CIN_ACHAT_CLIENT foreign key (IDCLIENT) references CLIENT(ID),
    constraint FK_CIN_ACHAT_VENTE foreign key (IDVENTE) references VENTE(ID),
    constraint UK_CIN_ACHAT_TOKEN unique (TOKEN_OPERATION),
    constraint UK_CIN_ACHAT_VENTE unique (IDVENTE),
    constraint CK_CIN_ACHAT_STATUT check (STATUT in (''EN_COURS'',''FACTUREE'',''ANNULEE'')))');

  ddl('create table CINEMA_BILLET (
    ID varchar2(30) primary key,
    IDRESERVATION varchar2(30),
    IDACHAT varchar2(30),
    IDSEANCE varchar2(30) not null,
    IDPLACE varchar2(30) not null,
    PRIX_APPLIQUE number(18,2) not null,
    STATUT varchar2(20) not null,
    IDVENTEDETAIL varchar2(255),
    DATE_CREATION timestamp default systimestamp not null,
    constraint FK_CIN_BILLET_RES foreign key (IDRESERVATION) references CINEMA_RESERVATION(ID),
    constraint FK_CIN_BILLET_ACHAT foreign key (IDACHAT) references CINEMA_ACHAT(ID),
    constraint FK_CIN_BILLET_SEANCE foreign key (IDSEANCE) references CINEMA_SEANCE(ID),
    constraint FK_CIN_BILLET_PLACE foreign key (IDPLACE) references CINEMA_PLACE(ID),
    constraint FK_CIN_BILLET_VDET foreign key (IDVENTEDETAIL) references VENTE_DETAILS(ID),
    constraint CK_CIN_BILLET_STATUT check (STATUT in (''RESERVEE'',''VENDUE'',''ANNULEE'')))');

  ddl('create unique index UK_CIN_BILLET_ACTIF on CINEMA_BILLET (
    case when STATUT in (''RESERVEE'',''VENDUE'') then IDSEANCE end,
    case when STATUT in (''RESERVEE'',''VENDUE'') then IDPLACE end)');

  ddl('create table CINEMA_PAIEMENT (
    ID varchar2(30) primary key,
    IDACHAT varchar2(30) not null,
    IDMVTCAISSE varchar2(255) not null,
    MONTANT number(18,2) not null check (MONTANT > 0),
    TOKEN_OPERATION varchar2(80) not null,
    DATE_PAIEMENT timestamp default systimestamp not null,
    constraint FK_CIN_PAY_ACHAT foreign key (IDACHAT) references CINEMA_ACHAT(ID),
    constraint FK_CIN_PAY_MVT foreign key (IDMVTCAISSE) references MOUVEMENTCAISSE(ID),
    constraint UK_CIN_PAY_TOKEN unique (TOKEN_OPERATION),
    constraint UK_CIN_PAY_MVT unique (IDMVTCAISSE))');

  ddl('create sequence SEQ_CINEMA_FILM start with 10 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_SALLE start with 10 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_RANGEE start with 10 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_PLACE start with 100 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_SEANCE start with 10 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_TARIF start with 20 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_RES start with 100 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_ACHAT start with 100 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_BILLET start with 1000 increment by 1 nocache');
  ddl('create sequence SEQ_CINEMA_PAY start with 100 increment by 1 nocache');
end;
/

merge into CINEMA_FILM d using (
  select 'FILM001' id, 'Film 1 - Démonstration' titre, 120 duree,
         'Film de démonstration pour les tarifs A=10000, B=7000, C=5000.' description from dual
) s on (d.id=s.id)
when not matched then insert (id,titre,duree_minutes,description,etat)
values (s.id,s.titre,s.duree,s.description,1);

merge into CINEMA_FILM d using (
  select 'FILM002' id, 'Film 2 - Démonstration' titre, 105 duree,
         'Film de démonstration pour les tarifs A=15000, B=12000, C=8000.' description from dual
) s on (d.id=s.id)
when not matched then insert (id,titre,duree_minutes,description,etat)
values (s.id,s.titre,s.duree,s.description,1);

merge into CINEMA_SALLE d using (select 'SALLE001' id, 'Salle Démonstration 15 places' nom from dual) s
on (d.id=s.id)
when not matched then insert (id,nom,etat) values (s.id,s.nom,1);

merge into CINEMA_RANGEE d using (select 'RANGEE_A' id,'A' code,1 ordre from dual) s
on (d.id=s.id) when not matched then insert (id,idsalle,code,ordre_affichage,etat)
values (s.id,'SALLE001',s.code,s.ordre,1);
merge into CINEMA_RANGEE d using (select 'RANGEE_B' id,'B' code,2 ordre from dual) s
on (d.id=s.id) when not matched then insert (id,idsalle,code,ordre_affichage,etat)
values (s.id,'SALLE001',s.code,s.ordre,1);
merge into CINEMA_RANGEE d using (select 'RANGEE_C' id,'C' code,3 ordre from dual) s
on (d.id=s.id) when not matched then insert (id,idsalle,code,ordre_affichage,etat)
values (s.id,'SALLE001',s.code,s.ordre,1);

begin
  for r in (select 'RANGEE_A' idrangee,'A' code from dual union all
            select 'RANGEE_B','B' from dual union all
            select 'RANGEE_C','C' from dual) loop
    for n in 1..5 loop
      merge into CINEMA_PLACE d
      using (select 'PLACE_'||r.code||n id, r.idrangee idrangee,
                    n numero, r.code||n code from dual) s
      on (d.id=s.id)
      when not matched then insert (id,idrangee,numero,code,etat)
      values (s.id,s.idrangee,s.numero,s.code,1);
    end loop;
  end loop;
end;
/

merge into CINEMA_SEANCE d using (
  select 'SEANCE001' id,'FILM001' idfilm,'SALLE001' idsalle,
         timestamp '2026-11-15 14:00:00' debut,timestamp '2026-11-15 16:00:00' fin from dual
) s on (d.id=s.id) when not matched then
insert (id,idfilm,idsalle,date_debut,date_fin,statut,etat)
values (s.id,s.idfilm,s.idsalle,s.debut,s.fin,'PROGRAMMEE',1);

merge into CINEMA_SEANCE d using (
  select 'SEANCE002' id,'FILM002' idfilm,'SALLE001' idsalle,
         timestamp '2026-11-15 18:00:00' debut,timestamp '2026-11-15 19:45:00' fin from dual
) s on (d.id=s.id) when not matched then
insert (id,idfilm,idsalle,date_debut,date_fin,statut,etat)
values (s.id,s.idfilm,s.idsalle,s.debut,s.fin,'PROGRAMMEE',1);

merge into CINEMA_TARIF d using (select 'TARIF_F1_A' id,'FILM001' f,'RANGEE_A' r,10000 p from dual) s
on (d.idfilm=s.f and d.idrangee=s.r) when not matched then
insert (id,idfilm,idrangee,prix,etat) values (s.id,s.f,s.r,s.p,1);
merge into CINEMA_TARIF d using (select 'TARIF_F1_B' id,'FILM001' f,'RANGEE_B' r,7000 p from dual) s
on (d.idfilm=s.f and d.idrangee=s.r) when not matched then
insert (id,idfilm,idrangee,prix,etat) values (s.id,s.f,s.r,s.p,1);
merge into CINEMA_TARIF d using (select 'TARIF_F1_C' id,'FILM001' f,'RANGEE_C' r,5000 p from dual) s
on (d.idfilm=s.f and d.idrangee=s.r) when not matched then
insert (id,idfilm,idrangee,prix,etat) values (s.id,s.f,s.r,s.p,1);
merge into CINEMA_TARIF d using (select 'TARIF_F2_A' id,'FILM002' f,'RANGEE_A' r,15000 p from dual) s
on (d.idfilm=s.f and d.idrangee=s.r) when not matched then
insert (id,idfilm,idrangee,prix,etat) values (s.id,s.f,s.r,s.p,1);
merge into CINEMA_TARIF d using (select 'TARIF_F2_B' id,'FILM002' f,'RANGEE_B' r,12000 p from dual) s
on (d.idfilm=s.f and d.idrangee=s.r) when not matched then
insert (id,idfilm,idrangee,prix,etat) values (s.id,s.f,s.r,s.p,1);
merge into CINEMA_TARIF d using (select 'TARIF_F2_C' id,'FILM002' f,'RANGEE_C' r,8000 p from dual) s
on (d.idfilm=s.f and d.idrangee=s.r) when not matched then
insert (id,idfilm,idrangee,prix,etat) values (s.id,s.f,s.r,s.p,1);

merge into AS_INGREDIENTS d using (
  select 'CINEMA_BILLET' id,'Billet de cinéma' libelle from dual union all
  select 'CINEMA_BILLET_A' id,'Billet cinéma rangée A' libelle from dual union all
  select 'CINEMA_BILLET_B','Billet cinéma rangée B' from dual union all
  select 'CINEMA_BILLET_C','Billet cinéma rangée C' from dual
) s on (d.id=s.id)
when not matched then insert
  (id,libelle,libellevente,unite,actif,categorieingredient,pv,isvente,isachat,
   compte_vente,tva,calorie,compose)
values
  (s.id,s.libelle,s.libelle,'UNT00005',1,'CATINGSERVICE',0,1,0,
   '706',0,0,0);

-- Répare uniquement les libellés de démonstration encodés deux fois lors d'une ancienne installation.
update CINEMA_FILM set TITRE=UNISTR('Film 1 - D\00E9monstration')
where ID='FILM001' and TITRE=UNISTR('Film 1 - D\00C3\00A9monstration');
update CINEMA_FILM set TITRE=UNISTR('Film 2 - D\00E9monstration')
where ID='FILM002' and TITRE=UNISTR('Film 2 - D\00C3\00A9monstration');
update CINEMA_SALLE set NOM=UNISTR('Salle D\00E9monstration 15 places')
where ID='SALLE001' and NOM=UNISTR('Salle D\00C3\00A9monstration 15 places');

declare
  n number;
begin
  select count(*) into n from MENUDYNAMIQUE where ID='MNDNCINEMA';
  if n=0 then
    insert into MENUDYNAMIQUE(ID,LIBELLE,ICONE,HREF,RANG,NIVEAU,ID_PERE)
    values('MNDNCINEMA','Cinéma','local_movies','#',14,1,null);
  end if;
  select count(*) into n from MENUDYNAMIQUE where ID='MNDNCINPLAN';
  if n=0 then
    insert into MENUDYNAMIQUE(ID,LIBELLE,ICONE,HREF,RANG,NIVEAU,ID_PERE)
    values('MNDNCINPLAN','Séances et billetterie','event_seat',
      'module.jsp?but=cinema/cinema-plan.jsp&currentMenu=MNDNCINPLAN',1,2,'MNDNCINEMA');
  end if;
  select count(*) into n from MENUDYNAMIQUE where ID='MNDNCINADMIN';
  if n=0 then
    insert into MENUDYNAMIQUE(ID,LIBELLE,ICONE,HREF,RANG,NIVEAU,ID_PERE)
    values('MNDNCINADMIN','Films, salles et tarifs','settings',
      'module.jsp?but=cinema/cinema-administration.jsp&currentMenu=MNDNCINADMIN',2,2,'MNDNCINEMA');
  end if;
  select count(*) into n from USERMENU where IDMENU='MNDNCINPLAN' and REFUSER='*';
  if n=0 then
    insert into USERMENU(ID,REFUSER,IDMENU,INTERDIT)
    values('USRMENCINPLAN','*','MNDNCINPLAN',0);
  end if;
  select count(*) into n from USERMENU where IDMENU='MNDNCINADMIN' and REFUSER='*';
  if n=0 then
    insert into USERMENU(ID,REFUSER,IDMENU,INTERDIT)
    values('USRMENCINADMIN','*','MNDNCINADMIN',0);
  end if;
  update MENUDYNAMIQUE set LIBELLE=UNISTR('Cin\00E9ma') where ID='MNDNCINEMA';
  update MENUDYNAMIQUE set LIBELLE=UNISTR('S\00E9ances et billetterie') where ID='MNDNCINPLAN';
end;
/

commit;
prompt Module cinema installe avec les donnees de demonstration.

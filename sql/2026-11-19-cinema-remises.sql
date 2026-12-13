set define off
whenever sqlerror exit failure rollback

begin
  execute immediate 'create table CINEMA_REMISE (
    ID varchar2(30) primary key,
    IDSALLE varchar2(30) not null,
    CATEGORIE_RESERVEE varchar2(30) not null,
    NOMBRE_PLACE number(5) not null,
    CATEGORIE_REMISE varchar2(30) not null,
    NOMBRE_PLACE_REMISE number(5) not null,
    VALEUR number(5,2) not null,
    constraint FK_CIN_REM_SALLE foreign key (IDSALLE) references CINEMA_SALLE(ID),
    constraint FK_CIN_REM_SOURCE foreign key (CATEGORIE_RESERVEE) references CINEMA_RANGEE(ID),
    constraint FK_CIN_REM_CIBLE foreign key (CATEGORIE_REMISE) references CINEMA_RANGEE(ID),
    constraint UK_CIN_REM_SOURCE unique (IDSALLE,CATEGORIE_RESERVEE),
    constraint CK_CIN_REM_SEUIL check (NOMBRE_PLACE > 0),
    constraint CK_CIN_REM_NOMBRE check (NOMBRE_PLACE_REMISE > 0),
    constraint CK_CIN_REM_VALEUR check (VALEUR > 0 and VALEUR <= 100),
    constraint CK_CIN_REM_DISTINCT check (CATEGORIE_RESERVEE <> CATEGORIE_REMISE))';
exception when others then
  if sqlcode <> -955 then raise; end if;
end;
/

begin
  execute immediate 'create sequence SEQ_CINEMA_REMISE start with 1 increment by 1 nocache';
exception when others then
  if sqlcode <> -955 then raise; end if;
end;
/

-- Exemple prêt pour la démonstration : 4 A donnent -50 % sur 1 B.
insert into CINEMA_REMISE
  (ID,IDSALLE,CATEGORIE_RESERVEE,NOMBRE_PLACE,CATEGORIE_REMISE,NOMBRE_PLACE_REMISE,VALEUR)
select 'REM'||lpad(SEQ_CINEMA_REMISE.nextval,6,'0'),s.id,a.id,4,b.id,1,50
from CINEMA_SALLE s
join CINEMA_RANGEE a on a.idsalle=s.id and a.code='A' and a.etat=1
join CINEMA_RANGEE b on b.idsalle=s.id and b.code='B' and b.etat=1
where s.etat=1 and not exists (
  select 1 from CINEMA_REMISE r
  where r.idsalle=s.id and r.categorie_reservee=a.id);

commit;

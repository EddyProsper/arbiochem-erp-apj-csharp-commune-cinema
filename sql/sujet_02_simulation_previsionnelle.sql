whenever sqlerror exit sql.sqlcode
set define off

declare
  n number;
begin
  select count(*) into n from user_tables where table_name='SIMULATIONZOOTECHNIQUE';
  if n=0 then execute immediate 'create table SIMULATIONZOOTECHNIQUE(
    ID varchar2(50) primary key, LIBELLE varchar2(200) not null,
    IDPROGRAMME varchar2(100) not null, IDSOUCHE varchar2(100),
    MODECALCUL varchar2(40) not null, DATEDEBUT date not null, DATEFIN date not null,
    DATEECLOSION date not null, EFFECTIFINITIAL number default 0 not null,
    DATEMISEENPARQUET date, EFFECTIFFEMELLE number, EFFECTIFMALE number default 0,
    DUREEVIESEMAINES number default 72,
    BESOINPOUSSINS number default 0 not null, TYPEFREQUENCE varchar2(20) not null,
    INTERVALLEFREQUENCE number default 1 not null, DELAIINCUBATION number default 21 not null,
    ETAT number default 1 not null,
    constraint FK_SIMZ_PROGRAMME foreign key(IDPROGRAMME) references PROGRAMMEZOOTECHNIQUE(ID),
    constraint CK_SIMZ_DATES check(DATEFIN>=DATEDEBUT),
    constraint CK_SIMZ_INTERVALLE check(INTERVALLEFREQUENCE>0),
    constraint CK_SIMZ_INCUB check(DELAIINCUBATION between 1 and 100))'; end if;

  select count(*) into n from user_tables where table_name='SIMULATIONZOOTECHNIQUEEVENEMENT';
  if n=0 then execute immediate 'create table SIMULATIONZOOTECHNIQUEEVENEMENT(
    ID varchar2(50) primary key, IDSIMULATION varchar2(50) not null,
    DATY date not null, TYPEEVENEMENT varchar2(40) not null, QTE number not null,
    REMARQUE varchar2(1000),
    constraint FK_SIMZE_SIM foreign key(IDSIMULATION) references SIMULATIONZOOTECHNIQUE(ID) on delete cascade,
    constraint CK_SIMZE_QTE check(QTE>0),
    constraint CK_SIMZE_TYPE check(TYPEEVENEMENT in(''MORTALITE_REPRODUCTRICE'',''VENTE_REPRODUCTRICE'',''ENTREE_REPRODUCTRICE'',''VENTE_POUSSIN'')))'; end if;

  select count(*) into n from user_sequences where sequence_name='SEQ_SIMULATIONZOO';
  if n=0 then execute immediate 'create sequence SEQ_SIMULATIONZOO start with 1 increment by 1 nocache nocycle'; end if;
  select count(*) into n from user_sequences where sequence_name='SEQ_SIMULATIONZOOEVT';
  if n=0 then execute immediate 'create sequence SEQ_SIMULATIONZOOEVT start with 1 increment by 1 nocache nocycle'; end if;
end;
/

-- Le programme de demonstration est une donnee configurable, jamais une constante du moteur.
declare
  n number; v_ponte number;
begin
  select count(*) into n from programmezootechnique where id='PZSIM2026';
  if n=0 then insert into programmezootechnique(id,code,idsouche,version,daty,etat)
    values('PZSIM2026','SIMULATION-80S','SOU003','V2',date '2026-01-01',11);
  else update programmezootechnique set code='SIMULATION-80S',version='V2',etat=11 where id='PZSIM2026'; end if;

  for i in 1..80 loop
    select count(*) into n from programmezootechniquedetails where idmere='PZSIM2026' and idsexe='0' and trim(age)=to_char(i);
    if n=0 then
      v_ponte:=case when i<18 then 0 when i=18 then 5 when i=19 then 15 when i=20 then 30
        when i=21 then 45 when i=22 then 60 when i=23 then 70 when i=24 then 78
        when i=25 then 84 when i between 26 and 45 then 88 when i between 46 and 55 then 82
        when i between 56 and 65 then 72 when i between 66 and 72 then 62 else 50 end;
      insert into programmezootechniquedetails
        (id,idmere,age,idsexe,mortalite,pontehebdomadaire,oacpourcentage,fertilite,tauxeclosion)
      values('PZSIMD'||lpad(i,3,'0'),'PZSIM2026',to_char(i),'0',
        case when i<=8 then .6 when i<=17 then .4 else .25 end,v_ponte,
        case when v_ponte>0 then 95 else 0 end,case when v_ponte>0 then 90 else 0 end,
        case when v_ponte>0 then 85 else 0 end);
    end if;
  end loop;
  commit;
end;
/

declare n number;
begin
  select count(*) into n from menudynamique where id='MNDNPREVZOOSIM';
  if n=0 then insert into menudynamique(id,libelle,icone,href,rang,niveau,id_pere)
    values('MNDNPREVZOOSIM','Simulations enregistr&eacute;es','analytics','module.jsp?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp&currentMenu=MNDNPREVZOOSIM',1,4,'MNDNPREVZOO'); end if;
  update menudynamique set libelle='Simulation et calendrier',icone='analytics',href='module.jsp?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp&currentMenu=MNDNPREVZOOSIM',rang=1 where id='MNDNPREVZOOSIM';
  update menudynamique set rang=2 where id='MNDNPREVZOOCAL';
  update menudynamique set rang=3 where id='MNDNPREVZOOVENTE';
  commit;
end;
/

exit

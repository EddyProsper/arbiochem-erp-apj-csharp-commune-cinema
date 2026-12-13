whenever sqlerror exit sql.sqlcode
set define off

declare
  n number;
begin
  select count(*) into n from user_tables
   where table_name='SIMULATIONZOOTECHNIQUEVENTE';
  if n=0 then
    execute immediate 'create table SIMULATIONZOOTECHNIQUEVENTE(
      ID varchar2(50) primary key,
      IDSIMULATION varchar2(50) not null,
      DATEVENTE date not null,
      IDCLIENT varchar2(100) not null,
      QTEPOULETS number default 0 not null,
      QTEOEUFS number default 0 not null,
      PRIXPOULET number(18,2) default 0 not null,
      PRIXOEUF number(18,2) default 0 not null,
      MONTANTTOTAL number(18,2) default 0 not null,
      MONTANTAVOIR number(18,2) default 0 not null,
      POULETSAVANT number default 0 not null,
      POULETSAPRES number default 0 not null,
      OEUFSAVANT number default 0 not null,
      OEUFSAPRES number default 0 not null,
      REMARQUE varchar2(1000),
      constraint FK_SIMZV_SIM foreign key(IDSIMULATION)
        references SIMULATIONZOOTECHNIQUE(ID) on delete cascade,
      constraint FK_SIMZV_CLIENT foreign key(IDCLIENT) references CLIENT(ID),
      constraint CK_SIMZV_QTE check(QTEPOULETS>=0 and QTEOEUFS>=0
        and QTEPOULETS+QTEOEUFS>0),
      constraint CK_SIMZV_PRIX check(PRIXPOULET>=0 and PRIXOEUF>=0))';
  end if;

  select count(*) into n from user_tables
   where table_name='SIMULATIONZOOTECHNIQUEVENTELOT';
  if n=0 then
    execute immediate 'create table SIMULATIONZOOTECHNIQUEVENTELOT(
      ID varchar2(50) primary key,
      IDVENTE varchar2(50) not null,
      TYPESTOCK varchar2(30) not null,
      REFERENCELOT varchar2(100),
      DATELOT date,
      QUANTITE number default 0 not null,
      MONTANT number(18,2) default 0 not null,
      ORDRE number default 1 not null,
      constraint FK_SIMZVL_VENTE foreign key(IDVENTE)
        references SIMULATIONZOOTECHNIQUEVENTE(ID) on delete cascade,
      constraint CK_SIMZVL_TYPE check(TYPESTOCK in
        (''REPRODUCTRICE'',''POUSSIN'',''OEUF'',''AVOIR'')),
      constraint CK_SIMZVL_VALEUR check(QUANTITE>=0 and MONTANT>=0))';
  end if;

  select count(*) into n from user_sequences
   where sequence_name='SEQ_SIMULATIONZOOVENTE';
  if n=0 then
    execute immediate 'create sequence SEQ_SIMULATIONZOOVENTE
      start with 1 increment by 1 nocache nocycle';
  end if;

  select count(*) into n from user_sequences
   where sequence_name='SEQ_SIMULATIONZOOVENTELOT';
  if n=0 then
    execute immediate 'create sequence SEQ_SIMULATIONZOOVENTELOT
      start with 1 increment by 1 nocache nocycle';
  end if;
end;
/

commit;
exit

whenever sqlerror exit sql.sqlcode
set define off

declare
  n number;
begin
  select count(*) into n from user_tab_columns
   where table_name='SIMULATIONZOOTECHNIQUE' and column_name='DATEMISEENPARQUET';
  if n=0 then
    execute immediate 'alter table SIMULATIONZOOTECHNIQUE add DATEMISEENPARQUET date';
  end if;

  select count(*) into n from user_tab_columns
   where table_name='SIMULATIONZOOTECHNIQUE' and column_name='EFFECTIFFEMELLE';
  if n=0 then
    execute immediate 'alter table SIMULATIONZOOTECHNIQUE add EFFECTIFFEMELLE number';
  end if;

  select count(*) into n from user_tab_columns
   where table_name='SIMULATIONZOOTECHNIQUE' and column_name='EFFECTIFMALE';
  if n=0 then
    execute immediate 'alter table SIMULATIONZOOTECHNIQUE add EFFECTIFMALE number';
  end if;

  select count(*) into n from user_tab_columns
   where table_name='SIMULATIONZOOTECHNIQUE' and column_name='DUREEVIESEMAINES';
  if n=0 then
    execute immediate 'alter table SIMULATIONZOOTECHNIQUE add DUREEVIESEMAINES number';
  end if;
end;
/

-- Synchronisation ciblee avec les donnees du professeur.
-- EFFECTIFINITIAL reste aligne sur l'effectif femelle pour la compatibilite.
update SIMULATIONZOOTECHNIQUE
   set DATEDEBUT=date '2026-01-01',
       DATEFIN=date '2026-12-31',
       DATEECLOSION=date '2026-01-13',
       DATEMISEENPARQUET=date '2026-01-20',
       EFFECTIFINITIAL=460,
       EFFECTIFFEMELLE=460,
       EFFECTIFMALE=5,
       DUREEVIESEMAINES=72,
       DELAIINCUBATION=21
 where ID='SIMZ000008';

-- Ancien alea du scenario a 2 000 reproductrices uniquement.
delete from SIMULATIONZOOTECHNIQUEEVENEMENT
 where IDSIMULATION='SIMZ000008'
   and DATY=date '2026-10-15'
   and TYPEEVENEMENT='MORTALITE_REPRODUCTRICE'
   and QTE=1000;

commit;
exit

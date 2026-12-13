whenever sqlerror exit sql.sqlcode
set define off

declare
  n number;
begin
  select count(*) into n from user_tab_columns
   where table_name='TRIAGEBATIMENTPARQUETDETAIL' and column_name='SANTE';
  if n=0 then
    execute immediate 'alter table TRIAGEBATIMENTPARQUETDETAIL add (SANTE number(2) default 10 not null)';
  end if;
  select count(*) into n from user_constraints
   where table_name='TRIAGEBATIMENTPARQUETDETAIL' and constraint_name='CK_TBPD_SANTE';
  if n=0 then
    execute immediate 'alter table TRIAGEBATIMENTPARQUETDETAIL add constraint CK_TBPD_SANTE check (SANTE between 1 and 10)';
  end if;
end;
/

create or replace view v_etat_sante_poussin as
select level id,
       to_char(level)||' - '||case when level between 1 and 5 then 'Malade' else 'Non malade' end val
  from dual connect by level<=10;

create or replace view triagebatparquetdetail_lib as
select d.id,d.idmere,d.idbatiment,d.idparquet,d.idsexe,d.idqualite,d.qte,d.sante,
       d.idbatimentdestination,d.idparquetdestination,
       bd.nombatiment idbatimentlib,pd.val idparquetlib,sx.val idsexelib,q.val idqualitelib,t.idlot,
       bd.nombatiment idbatimentdestinationlib,pd.val idparquetdestinationlib,
       case when d.sante between 1 and 5 then 'Malade' else 'Non malade' end santelib
  from triagebatimentparquetdetail d
  join triagebatimentparquet t on t.id=d.idmere
  left join batiment bd on bd.id=nvl(d.idbatimentdestination,d.idbatiment)
  left join parquet pd on pd.id=nvl(d.idparquetdestination,d.idparquet)
  left join sexe sx on sx.id=d.idsexe
  left join qualitepoussin q on q.id=d.idqualite;

exit

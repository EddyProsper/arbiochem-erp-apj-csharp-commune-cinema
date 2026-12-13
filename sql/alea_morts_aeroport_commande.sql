whenever sqlerror exit sql.sqlcode
set define off

declare
    n number;
begin
    select count(*) into n from user_tab_columns
     where table_name = 'RECEPTIONPOUSSINAEROPORT' and column_name = 'QTEMORTE';
    if n = 0 then
        execute immediate 'alter table RECEPTIONPOUSSINAEROPORT add (QTEMORTE number(18,2) default 0 not null)';
    end if;
end;
/

create or replace view receptionpoussinaeroport_lib as
select r.id, r.idlot, r.daty, r.qterecus, r.qtemorte, r.remarque,
       r.heuredepart, r.heurearrive, r.nbrcartonmale, r.nbrcartonfemelle,
       nvl(r.nbrcartonmale,0)+nvl(r.nbrcartonfemelle,0) nbrcartontotal,
       r.etat, r.idcommandepoussin, r.qtetheorique,
       l.nomlot idlotlib, c.id idcommandepoussinlib,
       case r.etat when 1 then 'CR&Eacute;&Eacute;' when 11 then 'VALID&Eacute;' when 0 then 'ANNUL&Eacute;' end etatlib
  from receptionpoussinaeroport r
  left join lot l on l.id=r.idlot
  left join commandepoussin c on c.id=r.idcommandepoussin;

create or replace view commandepoussin_lib as
select c.id, c.daty, c.idfournisseur, c.idsouche, c.qtecommande,
       c.prixunitaire, c.montantcommande, c.idlot, c.etat, c.remarque,
       f.nom idfournisseurlib, s.val idsouchelib, l.nomlot idlotlib,
       (select nvl(sum(r.qtemorte),0)
          from receptionpoussinaeroport r
         where r.idcommandepoussin=c.id and r.etat<>0) qtemorteaeroport,
       case c.etat when 1 then 'CR&Eacute;&Eacute;' when 11 then 'VALID&Eacute;' when 0 then 'ANNUL&Eacute;' end etatlib
  from commandepoussin c
  left join fournisseur f on f.id=c.idfournisseur
  left join souche s on s.id=c.idsouche
  left join lot l on l.id=c.idlot;

exit

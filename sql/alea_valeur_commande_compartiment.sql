whenever sqlerror exit sql.sqlcode
set define off

declare
    n number;
begin
    select count(*) into n from user_tab_columns
     where table_name = 'COMMANDEPOUSSIN' and column_name = 'PRIXUNITAIRE';
    if n = 0 then
        execute immediate 'alter table COMMANDEPOUSSIN add (PRIXUNITAIRE number(18,2) default 0 not null)';
    end if;
end;
/

update commandepoussin
   set prixunitaire = montantcommande / nullif(qtecommande, 0)
 where prixunitaire = 0;
commit;

declare
    n number;
begin
    select count(*) into n from user_constraints
     where table_name = 'COMMANDEPOUSSIN' and constraint_name = 'CK_CMDPOUSSIN_PU';
    if n = 0 then
        execute immediate 'alter table COMMANDEPOUSSIN add constraint CK_CMDPOUSSIN_PU check (PRIXUNITAIRE > 0)';
    end if;
end;
/

declare
    n number;
begin
    select count(*) into n from user_tab_columns
     where table_name = 'COMMANDEPOUSSIN' and column_name = 'MONTANTCOMMANDE';
    if n = 0 then
        execute immediate 'alter table COMMANDEPOUSSIN add (MONTANTCOMMANDE number(18,2) default 0 not null)';
    end if;
end;
/

-- Valeur de démonstration pour les commandes historiques créées avant cet aléa.
update commandepoussin
   set montantcommande = qtecommande * 1000
 where montantcommande = 0;
commit;

declare
    n number;
begin
    select count(*) into n from user_constraints
     where table_name = 'COMMANDEPOUSSIN' and constraint_name = 'CK_CMDPOUSSIN_MONTANT';
    if n = 0 then
        execute immediate 'alter table COMMANDEPOUSSIN add constraint CK_CMDPOUSSIN_MONTANT check (MONTANTCOMMANDE > 0)';
    end if;
end;
/

create or replace view commandepoussin_lib as
select c.id, c.daty, c.idfournisseur, c.idsouche, c.qtecommande,
       c.prixunitaire, c.montantcommande, c.idlot, c.etat, c.remarque,
       f.nom idfournisseurlib, s.val idsouchelib, l.nomlot idlotlib,
       case c.etat when 1 then 'CR&Eacute;&Eacute;' when 11 then 'VALID&Eacute;' when 0 then 'ANNUL&Eacute;' end etatlib
  from commandepoussin c
  left join fournisseur f on f.id=c.idfournisseur
  left join souche s on s.id=c.idsouche
  left join lot l on l.id=c.idlot;

create or replace view v_valeur_compartiment_commande as
with mouvements as (
    select a.idcommandepoussin, d.idbatiment, d.idparquet, d.qte
      from placementcompartimentdetail d
      join placementcompartiment pc on pc.id=d.idmere
      join receptionpoussinsite rs on rs.id=pc.idreceptionsite
      join receptionpoussinaeroport a on a.id=rs.idreceptionaeroport
     where pc.etat=11
    union all
    select a.idcommandepoussin, t.idbatimentsource, t.idparquetsource, -d.qte
      from triagebatimentparquetdetail d
      join triagebatimentparquet t on t.id=d.idmere
      join placementcompartiment pc on pc.id=t.idplacement
      join receptionpoussinsite rs on rs.id=pc.idreceptionsite
      join receptionpoussinaeroport a on a.id=rs.idreceptionaeroport
     where t.etat in (1,11)
       and (nvl(d.idbatimentdestination,d.idbatiment)<>t.idbatimentsource
         or nvl(d.idparquetdestination,d.idparquet)<>t.idparquetsource)
    union all
    select a.idcommandepoussin, nvl(d.idbatimentdestination,d.idbatiment),
           nvl(d.idparquetdestination,d.idparquet), d.qte
      from triagebatimentparquetdetail d
      join triagebatimentparquet t on t.id=d.idmere
      join placementcompartiment pc on pc.id=t.idplacement
      join receptionpoussinsite rs on rs.id=pc.idreceptionsite
      join receptionpoussinaeroport a on a.id=rs.idreceptionaeroport
     where t.etat in (1,11)
       and (nvl(d.idbatimentdestination,d.idbatiment)<>t.idbatimentsource
         or nvl(d.idparquetdestination,d.idparquet)<>t.idparquetsource)
), occupation as (
    select idcommandepoussin, idbatiment, idparquet, sum(qte) qtecontenue
      from mouvements
     group by idcommandepoussin, idbatiment, idparquet
    having sum(qte)>0
)
select o.idcommandepoussin||':'||o.idbatiment||':'||o.idparquet id,
       o.idcommandepoussin, c.montantcommande, c.qtecommande,
       round(c.montantcommande/nullif(c.qtecommande,0),2) prixunitaire,
       o.idbatiment, o.idparquet, b.nombatiment idbatimentlib, p.val idparquetlib,
       o.qtecontenue,
       round(c.montantcommande*o.qtecontenue/nullif(c.qtecommande,0),2) valeurcompartiment
  from occupation o
  join commandepoussin c on c.id=o.idcommandepoussin
  left join batiment b on b.id=o.idbatiment
  left join parquet p on p.id=o.idparquet;

exit



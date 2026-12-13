-- Tarifs demandés pour toutes les séances, dans toutes les salles actives.
-- Les billets et factures déjà émis conservent leur prix historique.
whenever sqlerror exit failure rollback
update CINEMA_TARIF_DATE d set PRIX = (
    select case r.CODE when 'A' then 10000 when 'B' then 20000
           when 'C' then 40000 when 'D' then 50000 end
    from CINEMA_RANGEE r where r.ID=d.IDRANGEE)
where exists (select 1 from CINEMA_RANGEE r where r.ID=d.IDRANGEE
              and r.CODE in ('A','B','C','D'));
update CINEMA_TARIF t set PRIX = (
    select case r.CODE when 'A' then 10000 when 'B' then 20000
           when 'C' then 40000 when 'D' then 50000 end
    from CINEMA_RANGEE r where r.ID=t.IDRANGEE)
where exists (select 1 from CINEMA_RANGEE r where r.ID=t.IDRANGEE
              and r.CODE in ('A','B','C','D'));
commit;

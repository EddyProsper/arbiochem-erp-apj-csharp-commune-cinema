whenever sqlerror exit sql.sqlcode rollback
set define off

-- Parametres transmis par le professeur (ISA Brown, pondeuse).
-- 1 oeuf/poule/jour = 7 oeufs/poule/semaine = 700 % dans
-- PROGRAMMEZOOTECHNIQUEDETAILS.PONTEHEBDOMADAIRE.
-- Aucune mortalite n'est indiquee dans le PDF : seule une mortalite saisie
-- comme evenement hypothetique reduira l'effectif.

merge into souche s
using (select 'SOUISA2026' id, 'ISA Brown' val from dual) source
on (s.id = source.id)
when matched then update set s.val = source.val
when not matched then insert (id, val, desce)
values (source.id, source.val, 'Pondeuse - parametres S5 2026');

merge into programmezootechnique p
using (select 'PZISA2026' id from dual) source
on (p.id = source.id)
when matched then update set
    p.code = 'ISA-BROWN-S5-2026',
    p.idsouche = 'SOUISA2026',
    p.version = 'PROF',
    p.etat = 11
when not matched then insert (id, code, idsouche, version, daty, etat)
values (source.id, 'ISA-BROWN-S5-2026', 'SOUISA2026', 'PROF', date '2026-01-01', 11);

begin
    for semaine in 1..72 loop
        merge into programmezootechniquedetails d
        using (select 'PZISAD' || lpad(semaine, 3, '0') id from dual) source
        on (d.id = source.id)
        when matched then update set
            d.idmere = 'PZISA2026',
            d.age = to_char(semaine),
            d.idsexe = '0',
            d.mortalite = 0,
            d.pontehebdomadaire = case when semaine < 21 then 0 else 700 end,
            d.oacpourcentage = 100,
            d.fertilite = 100,
            d.tauxeclosion = 100
        when not matched then insert
            (id, idmere, age, idsexe, mortalite, pontehebdomadaire,
             oacpourcentage, fertilite, tauxeclosion)
        values
            (source.id, 'PZISA2026', to_char(semaine), '0', 0,
             case when semaine < 21 then 0 else 700 end, 100, 100, 100);
    end loop;
end;
/

commit;

-- Verification attendue : 72 semaines ; 0 oeuf/jour avant 21 ; 1 ensuite.
select p.code, s.val as race, count(*) as semaines,
       min(case when to_number(d.age) >= 21 then d.pontehebdomadaire end)
           as ponte_hebdomadaire_des_21_semaines
from programmezootechnique p
join souche s on s.id = p.idsouche
join programmezootechniquedetails d on d.idmere = p.id and d.idsexe = '0'
where p.id = 'PZISA2026'
group by p.code, s.val;

exit

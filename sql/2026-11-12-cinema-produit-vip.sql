-- Complément idempotent pour les bases déjà chargées avant la correction
-- des lignes de facture par rangée. Le script de remplacement l'inclut aussi.
begin
  if user<>'ARBIOCHEMSTANDARD' then
    raise_application_error(-20001,'Schéma Oracle inattendu.');
  end if;
  insert into AS_INGREDIENTS
    (id,libelle,libellevente,unite,actif,categorieingredient,pv,isvente,isachat,
     compte_vente,tva,calorie,compose)
  select 'CINEMA_BILLET_D',unistr('Billet cin\00E9ma rang\00E9e D'),
         unistr('Billet cin\00E9ma rang\00E9e D'),'UNT00005',1,'CATINGSERVICE',0,1,0,
         '706',0,0,0 from dual
  where not exists(select 1 from AS_INGREDIENTS where id='CINEMA_BILLET_D');
  commit;
end;
/

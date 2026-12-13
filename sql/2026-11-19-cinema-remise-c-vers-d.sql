-- Dans chaque salle active : 5 places C donnent 100 % sur une seule place D.
-- Les autres règles de remise sont conservées. Réexécution sans doublon.
whenever sqlerror exit failure rollback
merge into CINEMA_REMISE m using (
    select s.ID IDSALLE, c.ID SOURCE_ID, d.ID CIBLE_ID
    from CINEMA_SALLE s
    join CINEMA_RANGEE c on c.IDSALLE=s.ID and c.CODE='C' and c.ETAT=1
    join CINEMA_RANGEE d on d.IDSALLE=s.ID and d.CODE='D' and d.ETAT=1
    where s.ETAT=1
) x on (m.IDSALLE=x.IDSALLE and m.CATEGORIE_RESERVEE=x.SOURCE_ID)
when matched then update set m.NOMBRE_PLACE=5, m.CATEGORIE_REMISE=x.CIBLE_ID,
    m.NOMBRE_PLACE_REMISE=1, m.VALEUR=100
when not matched then insert (ID,IDSALLE,CATEGORIE_RESERVEE,NOMBRE_PLACE,
    CATEGORIE_REMISE,NOMBRE_PLACE_REMISE,VALEUR)
    values ('REM'||lpad(SEQ_CINEMA_REMISE.nextval,6,'0'),x.IDSALLE,x.SOURCE_ID,
    5,x.CIBLE_ID,1,100);
commit;

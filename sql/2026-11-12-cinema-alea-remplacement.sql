-- Remplacement unique du jeu cinéma sur ARBIOCHEMSTANDARD.
-- Les anciennes lignes sont copiées dans BCIN121126_* avant effacement physique.
-- Exécuter dans SQL*Plus avec WHENEVER SQLERROR EXIT FAILURE ROLLBACK.
-- Ne pas rejouer : la présence des tables de sauvegarde bloque une seconde exécution.

declare
  v_schema varchar2(128);
  v_service varchar2(128);
  v_count number;
  procedure add_column(p_name varchar2, p_type varchar2) is
  begin
    select count(*) into v_count from user_tab_columns
     where table_name='CINEMA_FILM' and column_name=p_name;
    if v_count=0 then
      execute immediate 'alter table CINEMA_FILM add ('||p_name||' '||p_type||')';
    end if;
  end;
  procedure backup_table(p_name varchar2, p_select varchar2) is
  begin
    execute immediate 'create table '||p_name||' as '||p_select;
  end;
begin
  select user,sys_context('USERENV','SERVICE_NAME') into v_schema,v_service from dual;
  if v_schema<>'ARBIOCHEMSTANDARD' or lower(v_service)<>'xepdb1' then
    raise_application_error(-20001,'Schéma/service Oracle incorrect : '||v_schema||'/'||v_service);
  end if;
  select count(*) into v_count from user_tables where table_name like 'BCIN121126\_%' escape '\';
  if v_count<>0 then
    raise_application_error(-20002,'Sauvegarde BCIN121126_* déjà présente : arrêt pour éviter un second nettoyage.');
  end if;
  select count(*) into v_count from cinema_achat;
  if v_count<>8 then raise_application_error(-20003,'Le nombre d achats a changé depuis l audit.'); end if;
  select count(*) into v_count from cinema_paiement;
  if v_count<>5 then raise_application_error(-20004,'Le nombre de paiements a changé depuis l audit.'); end if;

  add_column('REALISATEUR','varchar2(160)');
  add_column('GENRE','varchar2(80)');
  add_column('CLASSIFICATION','varchar2(40)');

  backup_table('BCIN121126_FILM','select * from CINEMA_FILM');
  backup_table('BCIN121126_SALLE','select * from CINEMA_SALLE');
  backup_table('BCIN121126_RANGEE','select * from CINEMA_RANGEE');
  backup_table('BCIN121126_PLACE','select * from CINEMA_PLACE');
  backup_table('BCIN121126_SEANCE','select * from CINEMA_SEANCE');
  backup_table('BCIN121126_TARIF','select * from CINEMA_TARIF');
  backup_table('BCIN121126_RES','select * from CINEMA_RESERVATION');
  backup_table('BCIN121126_ACHAT','select * from CINEMA_ACHAT');
  backup_table('BCIN121126_BILLET','select * from CINEMA_BILLET');
  backup_table('BCIN121126_PAY','select * from CINEMA_PAIEMENT');
  backup_table('BCIN121126_VENTE','select v.* from VENTE v where v.id in (select idvente from CINEMA_ACHAT)');
  backup_table('BCIN121126_VDET','select d.* from VENTE_DETAILS d where d.idvente in (select idvente from CINEMA_ACHAT)');
  backup_table('BCIN121126_MVT','select m.* from MOUVEMENTCAISSE m where m.idorigine in (select idvente from CINEMA_ACHAT)');
  backup_table('BCIN121126_LIAISON','select l.* from LIAISONPAIEMENT l where l.id2 in (select idvente from CINEMA_ACHAT)');
  backup_table('BCIN121126_ECR','select e.* from COMPTA_ECRITURE e where e.idobjet in (select idvente from CINEMA_ACHAT union select idmvtcaisse from CINEMA_PAIEMENT)');
  backup_table('BCIN121126_SECR','select s.* from COMPTA_SOUS_ECRITURE s where s.idmere in (select id from BCIN121126_ECR)');
  backup_table('BCIN121126_LET','select l.* from COMPTA_LETTRAGE l where l.id in (select lettrage from BCIN121126_SECR)');
  backup_table('BCIN121126_MVTPREV','select p.* from MVTCAISSEPREVISION p where p.id1 in (select id from BCIN121126_MVT)');
end;
/

declare
  v_count number;
  v_day date;
  v_dow varchar2(3);
  v_room varchar2(1);
  v_row varchar2(1);
  v_start timestamp;
  procedure check_count(p_table varchar2,p_expected number) is
  begin
    execute immediate 'select count(*) from '||p_table into v_count;
    if v_count<>p_expected then
      raise_application_error(-20010,p_table||' : attendu '||p_expected||', obtenu '||v_count);
    end if;
  end;
  procedure add_show(p_film varchar2,p_room varchar2,p_day date,p_hh number,p_mm number,p_duration number) is
    v_start_local timestamp;
    v_id varchar2(30);
  begin
    v_start_local:=cast(p_day as timestamp)+numtodsinterval(p_hh*60+p_mm,'MINUTE');
    v_id:='SC_'||p_room||'_'||to_char(p_day,'YYYYMMDD')||'_'||lpad(p_hh,2,'0')||lpad(p_mm,2,'0');
    insert into CINEMA_SEANCE(id,idfilm,idsalle,date_debut,date_fin,statut,etat)
    values(v_id,p_film,'ALEA_SALLE_'||p_room,v_start_local,
           v_start_local+numtodsinterval(p_duration,'MINUTE'),'PROGRAMMEE',1);
  end;
begin
  check_count('BCIN121126_FILM',4);
  check_count('BCIN121126_SALLE',4);
  check_count('BCIN121126_SEANCE',5);
  check_count('BCIN121126_ACHAT',8);
  check_count('BCIN121126_PAY',5);
  check_count('BCIN121126_VENTE',8);
  check_count('BCIN121126_VDET',9);
  check_count('BCIN121126_MVT',5);
  check_count('BCIN121126_LIAISON',5);
  check_count('BCIN121126_ECR',13);
  check_count('BCIN121126_SECR',26);
  check_count('BCIN121126_LET',5);

  select count(*) into v_count from COMPTA_SOUS_ECRITURE
   where lettrage in (select id from BCIN121126_LET)
     and id not in (select id from BCIN121126_SECR);
  if v_count<>0 then raise_application_error(-20011,'Lettrage partagé avec une autre opération.'); end if;
  select count(*) into v_count from MOUVEMENTCAISSE
   where idorigine in (select idvente from BCIN121126_ACHAT)
     and id not in (select id from BCIN121126_MVT);
  if v_count<>0 then raise_application_error(-20012,'Autre encaissement lié à une facture cinéma.'); end if;

  delete from CINEMA_PAIEMENT;
  delete from LIAISONPAIEMENT where id in (select id from BCIN121126_LIAISON);
  delete from MVTCAISSEPREVISION where id in (select id from BCIN121126_MVTPREV);
  delete from COMPTA_SOUS_ECRITURE where id in (select id from BCIN121126_SECR);
  delete from COMPTA_LETTRAGE where id in (select id from BCIN121126_LET);
  delete from COMPTA_ECRITURE where id in (select id from BCIN121126_ECR);
  delete from CINEMA_BILLET;
  delete from CINEMA_RESERVATION;
  delete from CINEMA_ACHAT;
  delete from MOUVEMENTCAISSE where id in (select id from BCIN121126_MVT);
  delete from VENTE_DETAILS where id in (select id from BCIN121126_VDET);
  delete from VENTE where id in (select id from BCIN121126_VENTE);
  delete from CINEMA_REMISE;
  delete from CINEMA_TARIF_DATE;
  delete from CINEMA_TARIF;
  delete from CINEMA_SEANCE;
  delete from CINEMA_PLACE;
  delete from CINEMA_RANGEE;
  delete from CINEMA_SALLE;
  delete from CINEMA_FILM;

  insert into AS_INGREDIENTS
    (id,libelle,libellevente,unite,actif,categorieingredient,pv,isvente,isachat,
     compte_vente,tva,calorie,compose)
  select 'CINEMA_BILLET_D',unistr('Billet cin\00E9ma rang\00E9e D'),
         unistr('Billet cin\00E9ma rang\00E9e D'),'UNT00005',1,'CATINGSERVICE',0,1,0,
         '706',0,0,0 from dual
  where not exists(select 1 from AS_INGREDIENTS where id='CINEMA_BILLET_D');

  insert into CINEMA_FILM(id,titre,realisateur,genre,duree_minutes,classification,etat)
  values('ALEA_FILM_BAOBAB','Les Gardiens du Baobab','Hery Rakotomalala','Aventure',115,'Tous publics',1);
  insert into CINEMA_FILM(id,titre,realisateur,genre,duree_minutes,classification,etat)
  values('ALEA_FILM_ANALAMANGA','Nuit sur Analamanga','Fanja Andriamanana','Thriller',105,'-12',1);
  insert into CINEMA_FILM(id,titre,realisateur,genre,duree_minutes,classification,etat)
  values('ALEA_FILM_LEMURIEN',unistr('Le Petit L\00E9murien'),'Tojo Randrianarisoa','Animation',90,'Tous publics',1);

  for room_number in 1..3 loop
    v_room:=chr(64+room_number);
    insert into CINEMA_SALLE(id,nom,etat)
    values('ALEA_SALLE_'||v_room,'Salle '||v_room,1);
    for row_number in 1..4 loop
      v_row:=chr(64+row_number);
      insert into CINEMA_RANGEE(id,idsalle,code,ordre_affichage,etat)
      values('ALEA_RANG_'||v_room||'_'||v_row,'ALEA_SALLE_'||v_room,v_row,row_number,1);
      for seat_number in 1..5 loop
        insert into CINEMA_PLACE(id,idrangee,numero,code,etat)
        values('ALEA_PLACE_'||v_room||'_'||v_row||'_'||seat_number,
               'ALEA_RANG_'||v_room||'_'||v_row,seat_number,v_row||seat_number,1);
      end loop;
      for film_number in 1..3 loop
        insert into CINEMA_TARIF(id,idfilm,idrangee,prix,etat)
        values('ALEA_TAR_'||film_number||'_'||v_room||'_'||v_row,
               case film_number when 1 then 'ALEA_FILM_BAOBAB'
                                when 2 then 'ALEA_FILM_ANALAMANGA'
                                else 'ALEA_FILM_LEMURIEN' end,
               'ALEA_RANG_'||v_room||'_'||v_row,
               case when v_row in ('A','B') then 15000
                    when v_row='C' then 20000 else 30000 end,1);
      end loop;
    end loop;
  end loop;

  insert into CINEMA_TARIF_DATE(idfilm,idrangee,date_effet,prix)
    select idfilm,idrangee,timestamp '1900-01-01 00:00:00',prix from CINEMA_TARIF;

  for day_number in 0..14 loop
    v_day:=date '2026-11-16'+day_number;
    v_dow:=trim(to_char(v_day,'DY','NLS_DATE_LANGUAGE=ENGLISH'));
    if v_dow='MON' then
      add_show('ALEA_FILM_BAOBAB','A',v_day,14,0,115);
      add_show('ALEA_FILM_BAOBAB','A',v_day,20,0,115);
      add_show('ALEA_FILM_ANALAMANGA','B',v_day,14,0,105);
      add_show('ALEA_FILM_ANALAMANGA','B',v_day,17,0,105);
      add_show('ALEA_FILM_ANALAMANGA','B',v_day,20,0,105);
    elsif v_dow='TUE' then
      add_show('ALEA_FILM_ANALAMANGA','B',v_day,18,0,105);
      add_show('ALEA_FILM_LEMURIEN','C',v_day,14,0,90);
    elsif v_dow='WED' then
      add_show('ALEA_FILM_LEMURIEN','C',v_day,14,0,90);
      add_show('ALEA_FILM_LEMURIEN','C',v_day,17,0,90);
    elsif v_dow='THU' then
      add_show('ALEA_FILM_BAOBAB','A',v_day,14,0,115);
      add_show('ALEA_FILM_BAOBAB','A',v_day,17,0,115);
      add_show('ALEA_FILM_BAOBAB','A',v_day,20,0,115);
      add_show('ALEA_FILM_LEMURIEN','C',v_day,10,0,90);
    elsif v_dow='FRI' then
      add_show('ALEA_FILM_ANALAMANGA','B',v_day,17,0,105);
      add_show('ALEA_FILM_ANALAMANGA','B',v_day,20,0,105);
    elsif v_dow='SAT' then
      add_show('ALEA_FILM_LEMURIEN','C',v_day,14,0,90);
      add_show('ALEA_FILM_LEMURIEN','C',v_day,17,0,90);
    elsif v_dow='SUN' then
      add_show('ALEA_FILM_BAOBAB','A',v_day,15,0,115);
    end if;
  end loop;

  check_count('CINEMA_FILM',3);
  check_count('CINEMA_SALLE',3);
  check_count('CINEMA_RANGEE',12);
  check_count('CINEMA_PLACE',60);
  check_count('CINEMA_TARIF',36);
  check_count('CINEMA_SEANCE',41);
  check_count('CINEMA_RESERVATION',0);
  check_count('CINEMA_ACHAT',0);
  check_count('CINEMA_BILLET',0);
  check_count('CINEMA_PAIEMENT',0);
  select count(*) into v_count from VENTE where id in (select id from BCIN121126_VENTE);
  if v_count<>0 then raise_application_error(-20013,'Anciennes factures encore présentes.'); end if;
  commit;
exception when others then
  rollback;
  raise;
end;
/

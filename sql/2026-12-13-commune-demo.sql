-- Données fictives académiques. Réexécutable : MERGE sans écraser les modifications faites ensuite.
whenever sqlerror exit failure rollback
merge into COM_COMMUNE c using (select 'DEMO_COM_A' id from dual) s on (c.id=s.id)
when not matched then insert(id,nom,description,informations,etat)
values('DEMO_COM_A','Commune A','Commune fictive pour examen','Démonstration académique',1);
merge into COM_COMMUNE c using (select 'DEMO_COM_B' id from dual) s on (c.id=s.id)
when not matched then insert(id,nom,description,informations,etat)
values('DEMO_COM_B','Commune B','Commune extérieure fictive','Démonstration académique',1);

merge into COM_FOKONTANY f using (select 'DEMO_F1' id from dual) s on (f.id=s.id)
when not matched then insert(id,idcommune,nom,etat) values('DEMO_F1','DEMO_COM_A','F1',1);
merge into COM_FOKONTANY f using (select 'DEMO_F2' id from dual) s on (f.id=s.id)
when not matched then insert(id,idcommune,nom,etat) values('DEMO_F2','DEMO_COM_A','F2',1);
merge into COM_FOKONTANY f using (select 'DEMO_FB' id from dual) s on (f.id=s.id)
when not matched then insert(id,idcommune,nom,etat) values('DEMO_FB','DEMO_COM_B','Fokontany B',1);

merge into COM_PERSONNE p using (select 'DEMO_P01' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P01','Ranaivo','Jean','M',date '1998-03-12','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P02' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P02','Ranaivo','Lucie','F',date '2002-07-08','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P03' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P03','Ranaivo','Pierre','M',date '1973-02-10','MARIE',1);
merge into COM_PERSONNE p using (select 'DEMO_P04' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P04','Ranaivo','Aina','F',date '1975-04-23','MARIE',1);
merge into COM_PERSONNE p using (select 'DEMO_P05' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P05','Rakoto','Hery','M',date '1990-01-14','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P06' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P06','Rakoto','Mamy','F',date '1993-08-17','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P07' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P07','Rasoanaivo','Lalao','F',date '1988-06-02','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P08' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P08','Rasoanaivo','Tiana','M',date '1985-12-11','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P09' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P09','Andry','Saholy','F',date '2000-11-30','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P10' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P10','Andry','Solo','M',date '1999-09-04','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P11' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P11','Rakotomalala','Marie','F',date '2000-05-05','CELIBATAIRE',1);
merge into COM_PERSONNE p using (select 'DEMO_P12' id from dual) s on (p.id=s.id)
when not matched then insert(id,nom,prenom,sexe,date_naissance,situation,etat)
values('DEMO_P12','Razafy','Paul','M',date '1997-10-15','CELIBATAIRE',1);

merge into COM_LOGEMENT l using (select 'DEMO_L1' id from dual) s on (l.id=s.id)
when not matched then insert(id,reference,idfokontany,adresse,idproprietaire,latitude,longitude,etat)
values('DEMO_L1','L1','DEMO_F1','Rue des Manguiers','DEMO_P03',-18.9123456,47.5212345,1);
merge into COM_LOGEMENT l using (select 'DEMO_L2' id from dual) s on (l.id=s.id)
when not matched then insert(id,reference,idfokontany,adresse,idproprietaire,latitude,longitude,etat)
values('DEMO_L2','L2','DEMO_F1','Route du Marché','DEMO_P05',-18.9134567,47.5223456,1);
merge into COM_LOGEMENT l using (select 'DEMO_L3' id from dual) s on (l.id=s.id)
when not matched then insert(id,reference,idfokontany,adresse,idproprietaire,latitude,longitude,etat)
values('DEMO_L3','L3','DEMO_F2','Rue du Lac','DEMO_P08',-18.9201234,47.5301234,1);
merge into COM_LOGEMENT l using (select 'DEMO_L4' id from dual) s on (l.id=s.id)
when not matched then insert(id,reference,idfokontany,adresse,idproprietaire,latitude,longitude,etat)
values('DEMO_L4','L4','DEMO_F2','Chemin des Écoles','DEMO_P09',-18.9212345,47.5312345,1);
merge into COM_LOGEMENT l using (select 'DEMO_LB' id from dual) s on (l.id=s.id)
when not matched then insert(id,reference,idfokontany,adresse,idproprietaire,latitude,longitude,etat)
values('DEMO_LB','B1','DEMO_FB','Commune B','DEMO_P11',-18.9500000,47.5500000,1);

merge into COM_RESIDENCE r using (select 'DEMO_R01' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R01','DEMO_P01','DEMO_L1',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R02' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R02','DEMO_P02','DEMO_L1',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R03' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R03','DEMO_P03','DEMO_L1',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R04' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R04','DEMO_P04','DEMO_L2',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R05' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R05','DEMO_P05','DEMO_L2',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R06' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R06','DEMO_P06','DEMO_L2',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R07' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R07','DEMO_P07','DEMO_L3',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R08' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R08','DEMO_P08','DEMO_L3',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R09' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R09','DEMO_P09','DEMO_L4',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R10' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R10','DEMO_P10','DEMO_L4',date '2025-01-01',1);
merge into COM_RESIDENCE r using (select 'DEMO_R11' id from dual) s on (r.id=s.id)
when not matched then insert(id,idpersonne,idlogement,date_entree,principale) values('DEMO_R11','DEMO_P11','DEMO_LB',date '2025-01-01',1);

merge into COM_FILIATION x using (select 'DEMO_FIL1' id from dual) s on (x.id=s.id)
when not matched then insert(id,idenfant,idparent,type_parent) values('DEMO_FIL1','DEMO_P01','DEMO_P03','PERE');
merge into COM_FILIATION x using (select 'DEMO_FIL2' id from dual) s on (x.id=s.id)
when not matched then insert(id,idenfant,idparent,type_parent) values('DEMO_FIL2','DEMO_P01','DEMO_P04','MERE');
merge into COM_FILIATION x using (select 'DEMO_FIL3' id from dual) s on (x.id=s.id)
when not matched then insert(id,idenfant,idparent,type_parent) values('DEMO_FIL3','DEMO_P02','DEMO_P03','PERE');
merge into COM_FILIATION x using (select 'DEMO_FIL4' id from dual) s on (x.id=s.id)
when not matched then insert(id,idenfant,idparent,type_parent) values('DEMO_FIL4','DEMO_P02','DEMO_P04','MERE');

merge into COM_TYPE_ACTE a using (select 'DEMO_ACT_NAI' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_ACT_NAI','Acte de naissance',0,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_BUL_NAI' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_BUL_NAI','Bulletin de naissance',2000,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_CERT_RES' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_CERT_RES','Certificat de résidence',3000,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_ACT_DEC' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_ACT_DEC','Acte de décès',0,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_ACT_MAR' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_ACT_MAR','Acte de mariage',0,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_ACT_DIV' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_ACT_DIV','Acte de divorce',0,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_CERT_DOC' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_CERT_DOC','Certification de document',1000,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_LEG_SIGN' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_LEG_SIGN','Légalisation de signature',1000,1);
merge into COM_TYPE_ACTE a using (select 'DEMO_CIN' id from dual) s on (a.id=s.id)
when not matched then insert(id,designation,tarif,actif) values('DEMO_CIN','Demande de CIN',5000,1);

merge into COM_IMPOSITION i using (select 'DEMO_IMP_L1_2026' id from dual) s on (i.id=s.id)
when not matched then insert(id,idlogement,idredevable,annee,montant,statut)
values('DEMO_IMP_L1_2026','DEMO_L1','DEMO_P03',2026,120000,'DUE');
commit;

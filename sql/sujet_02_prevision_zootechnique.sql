whenever sqlerror exit sql.sqlcode
set define off

declare
    n number;
begin
    select count(*) into n from user_tables where table_name='VENTEREPRODUCTRICE';
    if n=0 then
        execute immediate 'create table VENTEREPRODUCTRICE (
            ID varchar2(50) not null,
            IDLOT varchar2(50) not null,
            DATY date not null,
            QTE number(18,2) not null,
            REMARQUE varchar2(1000),
            ETAT number default 1 not null,
            constraint PK_VENTEREPRODUCTRICE primary key (ID),
            constraint FK_VRP_LOT foreign key (IDLOT) references LOT(ID),
            constraint CK_VRP_QTE check (QTE>0)
        )';
    end if;

    select count(*) into n from user_sequences where sequence_name='SEQ_VENTEREPRODUCTRICE';
    if n=0 then execute immediate 'create sequence SEQ_VENTEREPRODUCTRICE start with 1 increment by 1 nocache nocycle'; end if;
end;
/

create or replace function GETSEQVENTEREPRODUCTRICE return number is
    retour number;
begin
    select SEQ_VENTEREPRODUCTRICE.nextval into retour from dual;
    return retour;
end;
/

create or replace view VENTEREPRODUCTRICE_LIB as
select v.id,v.idlot,v.daty,v.qte,v.remarque,v.etat,
       l.nomlot idlotlib,
       case v.etat when 1 then 'CR&Eacute;&Eacute;' when 11 then 'VALID&Eacute;' when 0 then 'ANNUL&Eacute;' end etatlib
  from ventereproductrice v
  join lot l on l.id=v.idlot;

declare
    n number;
begin
    select count(*) into n from menudynamique where id='MNDNPREVZOO';
    if n=0 then
        insert into menudynamique(id,libelle,icone,href,rang,niveau,id_pere)
        values('MNDNPREVZOO','Pr&eacute;vision zootechnique','event_note','#',11,3,'MENDYN178852629779187');
    end if;
    update menudynamique set libelle='Pr&eacute;vision zootechnique',icone='event_note',href='#' where id='MNDNPREVZOO';
    select count(*) into n from menudynamique where id='MNDNPREVZOOCAL';
    if n=0 then
        insert into menudynamique(id,libelle,icone,href,rang,niveau,id_pere)
        values('MNDNPREVZOOCAL','Calendrier janvier - d&eacute;cembre','date_range','module.jsp?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp&currentMenu=MNDNPREVZOOCAL',1,4,'MNDNPREVZOO');
    end if;
    update menudynamique set libelle='Calendrier janvier - d&eacute;cembre',icone='date_range',href='module.jsp?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp&currentMenu=MNDNPREVZOOCAL' where id='MNDNPREVZOOCAL';
    select count(*) into n from menudynamique where id='MNDNPREVZOOVENTE';
    if n=0 then
        insert into menudynamique(id,libelle,icone,href,rang,niveau,id_pere)
        values('MNDNPREVZOOVENTE','Ventes de reproductrices','shopping_cart','module.jsp?but=ferme/previsionzootechnique/ventereproductrice-liste.jsp&currentMenu=MNDNPREVZOOVENTE',2,4,'MNDNPREVZOO');
    end if;
    update menudynamique set libelle='Ventes de reproductrices',icone='shopping_cart',href='module.jsp?but=ferme/previsionzootechnique/ventereproductrice-liste.jsp&currentMenu=MNDNPREVZOOVENTE' where id='MNDNPREVZOOVENTE';
    commit;
end;
/

-- Programme pedagogique complet pour tester le scenario B sans lot reel.
-- Ces valeurs restent modifiables dans Programme Zoo-technique.
declare
    n number;
    v_ponte number;
begin
    select count(*) into n from programmezootechnique where id='PZSIM2026';
    if n=0 then
        insert into programmezootechnique(id,code,idsouche,version,daty,etat)
        values('PZSIM2026','SIMULATION-53S','SOU003','V1',date '2026-01-01',11);
    end if;
    select count(*) into n from programmezootechniquedetails where idmere='PZSIM2026' and idsexe='0';
    if n=0 then
        for i in 1..53 loop
            v_ponte := case
                when i<18 then 0 when i=18 then 5 when i=19 then 15 when i=20 then 30
                when i=21 then 45 when i=22 then 60 when i=23 then 70 when i=24 then 78
                when i=25 then 84 when i between 26 and 40 then 88
                when i between 41 and 45 then 84 when i between 46 and 49 then 78 else 70 end;
            insert into programmezootechniquedetails
                (id,idmere,age,idsexe,mortalite,pontehebdomadaire,oacpourcentage,fertilite,tauxeclosion)
            values
                ('PZSIMD'||lpad(i,3,'0'),'PZSIM2026',to_char(i),'0',
                 case when i<=8 then 0.6 when i<=17 then 0.4 else 0.25 end,
                 v_ponte,case when v_ponte>0 then 95 else 0 end,
                 case when v_ponte>0 then 90 else 0 end,
                 case when v_ponte>0 then 85 else 0 end);
        end loop;
    end if;
    commit;
end;
/

exit

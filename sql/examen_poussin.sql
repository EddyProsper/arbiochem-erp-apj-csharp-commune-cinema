-- Gestion des poussins - schema Oracle/APJ
-- Le script est volontairement rejouable sur le schema arbiochemstandard.

   set define off;

declare
   procedure exec_ddl (
      p_sql          clob,
      p_ignored_code number default null
   ) is
   begin
      execute immediate p_sql;
   exception
      when others then
         if p_ignored_code is null
         or (
            sqlcode <> p_ignored_code
            and not (
               p_ignored_code = -2264
               and sqlcode = -2275
            )
         ) then
            raise;
         end if;
   end;
begin
   exec_ddl(
      'create table COMMANDEPOUSSIN (
        ID varchar2(50) primary key,
        DATY date not null,
        IDFOURNISSEUR varchar2(255) not null,
        IDSOUCHE varchar2(50) not null,
        QTECOMMANDE number(12,2) not null,
        IDLOT varchar2(100) not null,
        ETAT number default 1 not null,
        REMARQUE varchar2(500),
        constraint CK_CMDPOUSSIN_QTE check (QTECOMMANDE > 0),
        constraint FK_CMDPOUSSIN_FOURN foreign key (IDFOURNISSEUR) references FOURNISSEUR(ID),
        constraint FK_CMDPOUSSIN_SOUCHE foreign key (IDSOUCHE) references SOUCHE(ID),
        constraint FK_CMDPOUSSIN_LOT foreign key (IDLOT) references LOT(ID)
    )',
      -955
   );
   exec_ddl(
      'create sequence SEQ_COMMANDEPOUSSIN start with 1 increment by 1 nocache',
      -955
   );
   exec_ddl(
      'alter table RECEPTIONPOUSSINAEROPORT add (IDCOMMANDEPOUSSIN varchar2(50))',
      -1430
   );
   exec_ddl(
      'alter table RECEPTIONPOUSSINAEROPORT add (QTETHEORIQUE number(12,2))',
      -1430
   );
   exec_ddl(
      'alter table RECEPTIONPOUSSINAEROPORT add constraint FK_RPA_COMMANDE foreign key (IDCOMMANDEPOUSSIN) references COMMANDEPOUSSIN(ID)'
      ,
      -2264
   );
   exec_ddl(
      'alter table RECEPTIONPOUSSINAEROPORT add constraint CK_RPA_QTE check (QTERECUS >= 0 and (QTETHEORIQUE is null or QTETHEORIQUE > 0) and (QTETHEORIQUE is null or QTERECUS <= QTETHEORIQUE))'
      ,
      -2264
   );
   exec_ddl(
      'create table RECEPTIONPOUSSINSITE (
        ID varchar2(50) primary key,
        IDRECEPTIONAEROPORT varchar2(50) not null,
        IDLOT varchar2(100) not null,
        DATY date not null,
        REMARQUE varchar2(500),
        ETAT number default 1 not null,
        constraint FK_RPS_AEROPORT foreign key (IDRECEPTIONAEROPORT) references RECEPTIONPOUSSINAEROPORT(ID),
        constraint FK_RPS_LOT foreign key (IDLOT) references LOT(ID)
    )',
      -955
   );
   exec_ddl(
      'create table RECEPTIONPOUSSINSITEDETAIL (
        ID varchar2(50) primary key,
        IDMERE varchar2(50) not null,
        SANTE number(2) not null,
        QTE number(12,2) not null,
        constraint CK_RPSD_SANTE check (SANTE between 0 and 10),
        constraint CK_RPSD_QTE check (QTE > 0),
        constraint FK_RPSD_MERE foreign key (IDMERE) references RECEPTIONPOUSSINSITE(ID)
    )',
      -955
   );
   exec_ddl(
      'create sequence SEQ_RECEPTIONPOUSSINSITE start with 1 increment by 1 nocache',
      -955
   );
   exec_ddl(
      'create sequence SEQ_RECEPTIONPOUSSINSITEDET start with 1 increment by 1 nocache',
      -955
   );
   exec_ddl(
      'create table PLACEMENTCOMPARTIMENT (
        ID varchar2(50) primary key,
        IDRECEPTIONSITE varchar2(50) not null,
        IDLOT varchar2(100) not null,
        DATY date not null,
        ETAT number default 1 not null,
        constraint FK_PC_RECEPTIONSITE foreign key (IDRECEPTIONSITE) references RECEPTIONPOUSSINSITE(ID),
        constraint FK_PC_LOT foreign key (IDLOT) references LOT(ID)
    )',
      -955
   );
   exec_ddl(
      'create table PLACEMENTCOMPARTIMENTDETAIL (
        ID varchar2(50) primary key,
        IDMERE varchar2(50) not null,
        IDBATIMENT varchar2(50) not null,
        IDPARQUET varchar2(50) not null,
        QTE number(12,2) not null,
        constraint CK_PCD_QTE check (QTE > 0),
        constraint FK_PCD_MERE foreign key (IDMERE) references PLACEMENTCOMPARTIMENT(ID),
        constraint FK_PCD_BATIMENT foreign key (IDBATIMENT) references BATIMENT(ID),
        constraint FK_PCD_PARQUET foreign key (IDPARQUET) references PARQUET(ID)
    )',
      -955
   );
   exec_ddl(
      'create sequence SEQ_PLACEMENTCOMPARTIMENT start with 1 increment by 1 nocache',
      -955
   );
   exec_ddl(
      'create sequence SEQ_PLACEMENTCOMPARTDET start with 1 increment by 1 nocache',
      -955
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUET add (IDPLACEMENT varchar2(50))',
      -1430
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUET add (IDBATIMENTSOURCE varchar2(50))',
      -1430
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUET add (IDPARQUETSOURCE varchar2(50))',
      -1430
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUET add constraint FK_TBP_PLACEMENT foreign key (IDPLACEMENT) references PLACEMENTCOMPARTIMENT(ID)'
      ,
      -2264
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUET add constraint FK_TBP_BATSOURCE foreign key (IDBATIMENTSOURCE) references BATIMENT(ID)'
      ,
      -2264
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUET add constraint FK_TBP_PARQSOURCE foreign key (IDPARQUETSOURCE) references PARQUET(ID)'
      ,
      -2264
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUETDETAIL add (IDBATIMENTDESTINATION varchar2(50))',
      -1430
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUETDETAIL add (IDPARQUETDESTINATION varchar2(50))',
      -1430
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUETDETAIL add constraint FK_TBPD_BATDEST foreign key (IDBATIMENTDESTINATION) references BATIMENT(ID)'
      ,
      -2264
   );
   exec_ddl(
      'alter table TRIAGEBATIMENTPARQUETDETAIL add constraint FK_TBPD_PARQDEST foreign key (IDPARQUETDESTINATION) references PARQUET(ID)'
      ,
      -2264
   );
end;
/

create or replace function getseqcommandepoussin return number is
   retour number;
begin
   select seq_commandepoussin.nextval
     into retour
     from dual;   return retour;
end;
/
create or replace function getseqreceptionpoussinsite return number is
   retour number;
begin
   select seq_receptionpoussinsite.nextval
     into retour
     from dual;   return retour;
end;
/
create or replace function getseqreceptionpoussinsitedet return number is
   retour number;
begin
   select seq_receptionpoussinsitedet.nextval
     into retour
     from dual;   return retour;
end;
/
create or replace function getseqplacementcompartiment return number is
   retour number;
begin
   select seq_placementcompartiment.nextval
     into retour
     from dual;   return retour;
end;
/
create or replace function getseqplacementcompartdet return number is
   retour number;
begin
   select seq_placementcompartdet.nextval
     into retour
     from dual;   return retour;
end;
/

create or replace view commandepoussin_lib as
   select c.id,
          c.daty,
          c.idfournisseur,
          c.idsouche,
          c.qtecommande,
          c.idlot,
          c.etat,
          c.remarque,
          f.nom as idfournisseurlib,
          s.val as idsouchelib,
          l.nomlot as idlotlib,
          case c.etat
             when 1  then
                'CR&Eacute;&Eacute;'
             when 11 then
                'VALID&Eacute;'
             when 0  then
                'ANNUL&Eacute;'
          end as etatlib
     from commandepoussin c
     left join fournisseur f
   on f.id = c.idfournisseur
     left join souche s
   on s.id = c.idsouche
     left join lot l
   on l.id = c.idlot;

create or replace view receptionpoussinaeroport_lib as
   select r.id,
          r.idlot,
          r.daty,
          r.qterecus,
          r.remarque,
          r.heuredepart,
          r.heurearrive,
          r.nbrcartonmale,
          r.nbrcartonfemelle,
          nvl(
             r.nbrcartonmale,
             0
          ) + nvl(
             r.nbrcartonfemelle,
             0
          ) as nbrcartontotal,
          r.etat,
          r.idcommandepoussin,
          r.qtetheorique,
          l.nomlot as idlotlib,
          c.id as idcommandepoussinlib,
          case r.etat
             when 1  then
                'CR&Eacute;&Eacute;'
             when 11 then
                'VALID&Eacute;'
             when 0  then
                'ANNUL&Eacute;'
          end as etatlib
     from receptionpoussinaeroport r
     left join lot l
   on l.id = r.idlot
     left join commandepoussin c
   on c.id = r.idcommandepoussin;

create or replace view receptionpoussinsite_lib as
   select r.id,
          r.idreceptionaeroport,
          r.idlot,
          r.daty,
          r.remarque,
          r.etat,
          a.id as idreceptionaeroportlib,
          l.nomlot as idlotlib,
          a.qterecus as qterecueaeroport,
          nvl(
             sum(
                case
                   when d.sante = 0 then
                      d.qte
                   else
                      0
                end
             ),
             0
          ) as qtemorte,
          nvl(
             sum(
                case
                   when d.sante > 0 then
                      d.qte
                   else
                      0
                end
             ),
             0
          ) as qtevivante,
          case r.etat
             when 1  then
                'CR&Eacute;&Eacute;'
             when 11 then
                'VALID&Eacute;'
             when 0  then
                'ANNUL&Eacute;'
          end as etatlib
     from receptionpoussinsite r
     join receptionpoussinaeroport a
   on a.id = r.idreceptionaeroport
     left join lot l
   on l.id = r.idlot
     left join receptionpoussinsitedetail d
   on d.idmere = r.id
    group by r.id,
             r.idreceptionaeroport,
             r.idlot,
             r.daty,
             r.remarque,
             r.etat,
             a.id,
             l.nomlot,
             a.qterecus;

create or replace view receptionpoussinsitedetail_lib as
   select d.id,
          d.idmere,
          d.sante,
          d.qte,
          case
             when d.sante = 0 then
                'Mort'
             else
                'Vivant - sant&eacute; ' || d.sante
          end as santelib
     from receptionpoussinsitedetail d;

create or replace view placementcompartiment_lib as
   select p.id,
          p.idreceptionsite,
          p.idlot,
          p.daty,
          p.etat,
          r.id as idreceptionsitelib,
          l.nomlot as idlotlib,
          nvl(
             sum(d.qte),
             0
          ) as qteplacee,
          case p.etat
             when 1  then
                'CR&Eacute;&Eacute;'
             when 11 then
                'VALID&Eacute;'
             when 0  then
                'ANNUL&Eacute;'
          end as etatlib
     from placementcompartiment p
     join receptionpoussinsite r
   on r.id = p.idreceptionsite
     left join lot l
   on l.id = p.idlot
     left join placementcompartimentdetail d
   on d.idmere = p.id
    group by p.id,
             p.idreceptionsite,
             p.idlot,
             p.daty,
             p.etat,
             r.id,
             l.nomlot;

create or replace view placementcompartimentdetail_lib as
   select d.id,
          d.idmere,
          d.idbatiment,
          d.idparquet,
          d.qte,
          b.nombatiment as idbatimentlib,
          p.val as idparquetlib,
          m.idlot
     from placementcompartimentdetail d
     join placementcompartiment m
   on m.id = d.idmere
     left join batiment b
   on b.id = d.idbatiment
     left join parquet p
   on p.id = d.idparquet;

-- Une ligne par lot et compartiment. Les effectifs de configuration existants sont inclus.
create or replace view v_occupation_parquet as
   select idbatiment,
          idparquet,
          idlot,
          sum(qte) as qteoccupee
     from (
      select bd.idmere as idbatiment,
             bd.idparquet,
             nvl(
                bd.idlot,
                'SANS_LOT'
             ) as idlot,
             nvl(
                bd.effectif,
                0
             ) as qte
        from batimentdetail bd
       where nvl(
         bd.effectif,
         0
      ) <> 0
      union all
      select d.idbatiment,
             d.idparquet,
             p.idlot,
             d.qte
        from placementcompartimentdetail d
        join placementcompartiment p
      on p.id = d.idmere
       where p.etat = 11
      union all
      select t.idbatimentsource,
             t.idparquetsource,
             t.idlot,
             - d.qte
        from triagebatimentparquet t
        join triagebatimentparquetdetail d
      on d.idmere = t.id
       where t.etat = 11
         and ( nvl(
         d.idbatimentdestination,
         d.idbatiment
      ) <> t.idbatimentsource
          or nvl(
         d.idparquetdestination,
         d.idparquet
      ) <> t.idparquetsource )
      union all
      select nvl(
         d.idbatimentdestination,
         d.idbatiment
      ),
             nvl(
                d.idparquetdestination,
                d.idparquet
             ),
             t.idlot,
             d.qte
        from triagebatimentparquet t
        join triagebatimentparquetdetail d
      on d.idmere = t.id
       where t.etat = 11
         and ( nvl(
         d.idbatimentdestination,
         d.idbatiment
      ) <> t.idbatimentsource
          or nvl(
         d.idparquetdestination,
         d.idparquet
      ) <> t.idparquetsource )
   ) x
    group by idbatiment,
             idparquet,
             idlot;

begin
   execute immediate 'drop view V_CAPACITE_DISPO_PARQUET';
exception
   when others then
      if sqlcode <> -942 then
         raise;
      end if;
end;
/

create or replace view triagebatimentparquet_lib as
   select t.id,
          t.daty,
          t.idlot,
          t.dispomale,
          t.dispofemelle,
          t.etat,
          t.idplacement,
          t.idbatimentsource,
          t.idparquetsource,
          l.nomlot as idlotlib,
          s.val as idsouchelib,
          b.nombatiment as idbatimentsourcelib,
          p.val as idparquetsourcelib,
          case t.etat
             when 1  then
                'CR&Eacute;&Eacute;'
             when 11 then
                'VALID&Eacute;'
             when 0  then
                'ANNUL&Eacute;'
          end as etatlib,
          cast(null as varchar2(50)) as ecartfemelle,
          cast(null as varchar2(50)) as ecartmale
     from triagebatimentparquet t
     left join lot l
   on l.id = t.idlot
     left join souche s
   on s.id = l.idsouche
     left join batiment b
   on b.id = t.idbatimentsource
     left join parquet p
   on p.id = t.idparquetsource;

create or replace view triagebatparquetdetail_lib as
   select d.id,
          d.idmere,
          d.idbatiment,
          d.idparquet,
          d.idsexe,
          d.idqualite,
          d.qte,
          d.idbatimentdestination,
          d.idparquetdestination,
          bd.nombatiment as idbatimentlib,
          pd.val as idparquetlib,
          sx.val as idsexelib,
          q.val as idqualitelib,
          t.idlot,
          bd.nombatiment as idbatimentdestinationlib,
          pd.val as idparquetdestinationlib
     from triagebatimentparquetdetail d
     join triagebatimentparquet t
   on t.id = d.idmere
     left join batiment bd
   on bd.id = nvl(
      d.idbatimentdestination,
      d.idbatiment
   )
     left join parquet pd
   on pd.id = nvl(
      d.idparquetdestination,
      d.idparquet
   )
     left join sexe sx
   on sx.id = d.idsexe
     left join qualitepoussin q
   on q.id = d.idqualite;

-- La recreation de la vue mere invalide temporairement cette vue historique.
alter view receptionpoussinaedetail_lib compile;

-- Acces aux nouveaux modules depuis Ferme > Poussiniere.
declare
   procedure ajouter_menu (
      p_id      varchar2,
      p_libelle varchar2,
      p_href    varchar2,
      p_rang    number,
      p_niveau  number,
      p_pere    varchar2
   ) is
   begin
      insert into menudynamique (
         id,
         libelle,
         icone,
         href,
         rang,
         niveau,
         id_pere
      )
         select p_id,
                p_libelle,
                null,
                p_href,
                p_rang,
                p_niveau,
                p_pere
           from dual
          where not exists (
            select 1
              from menudynamique
             where id = p_id
         );
   end;
begin
   ajouter_menu(
      'MNDNPOUSSINCMD',
      'Commande de poussins',
      '#',
      4,
      3,
      'MENDYN178852629779187'
   );
   ajouter_menu(
      'MNDNPOUSSINCMD01',
      'Saisie',
      'module.jsp?but=ferme/commandepoussin/commandepoussin-saisie.jsp',
      1,
      4,
      'MNDNPOUSSINCMD'
   );
   ajouter_menu(
      'MNDNPOUSSINCMD02',
      'Liste',
      'module.jsp?but=ferme/commandepoussin/commandepoussin-liste.jsp',
      2,
      4,
      'MNDNPOUSSINCMD'
   );
   ajouter_menu(
      'MNDNPOUSSINSITE',
      'Reception site / tokotany',
      '#',
      6,
      3,
      'MENDYN178852629779187'
   );
   ajouter_menu(
      'MNDNPOUSSINSITE01',
      'Saisie',
      'module.jsp?but=ferme/receptionsite/receptionsite-saisie.jsp',
      1,
      4,
      'MNDNPOUSSINSITE'
   );
   ajouter_menu(
      'MNDNPOUSSINSITE02',
      'Liste',
      'module.jsp?but=ferme/receptionsite/receptionsite-liste.jsp',
      2,
      4,
      'MNDNPOUSSINSITE'
   );
   ajouter_menu(
      'MNDNPOUSSINPLACE',
      'Placement compartiment',
      '#',
      7,
      3,
      'MENDYN178852629779187'
   );
   ajouter_menu(
      'MNDNPOUSSINPLACE01',
      'Saisie',
      'module.jsp?but=ferme/placementcompartiment/placementcompartiment-saisie.jsp',
      1,
      4,
      'MNDNPOUSSINPLACE'
   );
   ajouter_menu(
      'MNDNPOUSSINPLACE02',
      'Liste',
      'module.jsp?but=ferme/placementcompartiment/placementcompartiment-liste.jsp',
      2,
      4,
      'MNDNPOUSSINPLACE'
   );
end;
/

commit;

pro    Verification des objets gestion poussins
select object_name,
       object_type,
       status
  from user_objects
 where object_name in ( 'COMMANDEPOUSSIN',
                        'RECEPTIONPOUSSINSITE',
                        'RECEPTIONPOUSSINSITEDETAIL',
                        'PLACEMENTCOMPARTIMENT',
                        'PLACEMENTCOMPARTIMENTDETAIL',
                        'V_OCCUPATION_PARQUET',
                        'TRIAGEBATIMENTPARQUET' )
 order by object_name;


 SELECT id, idmere, idsexe, qte
FROM triagebatimentparquetdetail
ORDER BY id;

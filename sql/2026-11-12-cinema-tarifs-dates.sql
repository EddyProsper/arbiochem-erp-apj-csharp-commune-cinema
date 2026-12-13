set define off
whenever sqlerror exit failure rollback

begin
  execute immediate 'create table CINEMA_TARIF_DATE (
    IDFILM varchar2(30) not null,
    IDRANGEE varchar2(30) not null,
    DATE_EFFET timestamp not null,
    PRIX number(18,2) not null,
    constraint PK_CIN_TARIF_DATE primary key (IDFILM,IDRANGEE,DATE_EFFET),
    constraint FK_CIN_TD_FILM foreign key (IDFILM) references CINEMA_FILM(ID),
    constraint FK_CIN_TD_RANGEE foreign key (IDRANGEE) references CINEMA_RANGEE(ID),
    constraint CK_CIN_TD_PRIX check (PRIX >= 0))';
exception when others then
  if sqlcode <> -955 then raise; end if;
end;
/

-- Le tarif existant devient la version initiale ; les factures restent inchangees.
merge into CINEMA_TARIF_DATE d
using (select idfilm,idrangee,prix from CINEMA_TARIF where etat=1) s
on (d.idfilm=s.idfilm and d.idrangee=s.idrangee
    and d.date_effet=timestamp '1900-01-01 00:00:00')
when not matched then insert (idfilm,idrangee,date_effet,prix)
values (s.idfilm,s.idrangee,timestamp '1900-01-01 00:00:00',s.prix);

commit;

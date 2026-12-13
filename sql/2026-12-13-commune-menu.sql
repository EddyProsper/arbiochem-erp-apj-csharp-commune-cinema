set define off
whenever sqlerror exit failure rollback

merge into MENUDYNAMIQUE m using (select 'MNDCOMMUNE' id from dual) s on (m.id=s.id)
when matched then update set m.LIBELLE='Commune',m.ICONE='account_balance',
  m.HREF='commune/commune-entree.jsp',m.RANG=15,m.NIVEAU=1,m.ID_PERE=null
when not matched then insert(ID,LIBELLE,ICONE,HREF,RANG,NIVEAU,ID_PERE)
  values('MNDCOMMUNE','Commune','account_balance','commune/commune-entree.jsp',15,1,null);

merge into USERMENU m using (select 'USRMENCOMMUNE' id from dual) s on (m.id=s.id)
when matched then update set m.REFUSER='*',m.IDMENU='MNDCOMMUNE',m.INTERDIT=0
when not matched then insert(ID,REFUSER,IDMENU,INTERDIT)
  values('USRMENCOMMUNE','*','MNDCOMMUNE',0);

commit;

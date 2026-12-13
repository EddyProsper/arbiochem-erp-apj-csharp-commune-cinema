set define off
whenever sqlerror exit failure rollback

update MENUDYNAMIQUE
set HREF = 'module.jsp?but=cinema/cinema-dotnet.jsp&view=plan&currentMenu=MNDNCINPLAN'
where ID = 'MNDNCINPLAN';

update MENUDYNAMIQUE
set HREF = 'module.jsp?but=cinema/cinema-dotnet.jsp&view=admin&currentMenu=MNDNCINADMIN'
where ID = 'MNDNCINADMIN';

commit;

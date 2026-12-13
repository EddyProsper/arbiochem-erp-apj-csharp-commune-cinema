<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.*,ferme.previsionzootechnique.*,ferme.lot.LotLib" %>
<%
try {
    VenteReproductrice o = new VenteReproductrice();
    PageInsert pi = new PageInsert(o, request, (user.UserEJB) session.getValue("u"));
    pi.setLien((String) session.getValue("lien"));
    pi.setTitre("Saisie d'une vente de reproductrices");
    pi.getFormu().changerEnChamp(new Liste[]{
        new Liste("idLot", new LotLib(), "nomlot", "id")
    });
    pi.getFormu().getChamp("etat").setVisible(false);
    pi.getFormu().getChamp("idLot").setLibelle("Lot de reproductrices");
    pi.getFormu().getChamp("daty").setLibelle("Date de vente");
    pi.getFormu().getChamp("qte").setLibelle("Nombre de femelles vendues");
    pi.getFormu().setOrdre(new String[]{"idLot", "daty", "qte", "remarque"});
    pi.preparerDataFormu();
    pi.getFormu().makeHtmlInsertTabIndex();
%>
<div class="content-wrapper">
    <h1><%=pi.getTitre()%></h1>
    <form action="<%=pi.getLien()%>?but=apresTarif.jsp" method="post">
        <%=pi.getFormu().getHtmlInsert()%>
        <input name="acte" type="hidden" value="insert">
        <input name="bute" type="hidden"
               value="ferme/previsionzootechnique/ventereproductrice-fiche.jsp">
        <input name="classe" type="hidden"
               value="ferme.previsionzootechnique.VenteReproductrice">
        <input name="nomtable" type="hidden" value="VENTEREPRODUCTRICE">
    </form>
</div>
<%
} catch (Exception e) {
    e.printStackTrace();
%>
<script>
    alert('<%=e.getMessage()%>');
    history.back();
</script>
<% } %>

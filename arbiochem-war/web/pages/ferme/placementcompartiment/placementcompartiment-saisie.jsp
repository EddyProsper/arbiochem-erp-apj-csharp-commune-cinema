<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.*,ferme.placementcompartiment.*,ferme.receptionsite.ReceptionPoussinSiteLib,ferme.configuration.*" %>
<%
try {
    PlacementCompartiment mere = new PlacementCompartiment();
    PlacementCompartimentDetail fille = new PlacementCompartimentDetail();
    int nombreLignes = 10;
    PageInsertMultiple pi = new PageInsertMultiple(
        mere, fille, request, nombreLignes, (user.UserEJB) session.getValue("u")
    );
    pi.setLien((String) session.getValue("lien"));
    pi.setTitre("Placement des poussins vivants");
    pi.getFormu().changerEnChamp(new Liste[]{
        new Liste("idReceptionSite", new ReceptionPoussinSiteLib(), "id", "id")
    });

    String reception = request.getParameter("idReceptionSite");
    if (reception != null && !reception.isEmpty()) {
        pi.getFormu().getChamp("idReceptionSite").setDefaut(reception);
        pi.getFormu().getChamp("idReceptionSite").setAutre("readonly");
    }
    pi.getFormu().getChamp("idLot").setVisible(false);
    pi.getFormu().getChamp("etat").setVisible(false);

    Liste batiment = new Liste("idBatiment", new Batiment(), "nomBatiment", "id");
    Liste parquet = new Liste("idParquet", new ParquetBatiment(), "val", "id");
    batiment.setDeroulanteDependante(parquet, "idbatiment", "onchange");
    pi.getFormufle().changerEnChamp(new Liste[]{batiment, parquet});
    Champ.setVisible(pi.getFormufle().getChampFille("id"), false);
    Champ.setVisible(pi.getFormufle().getChampFille("idMere"), false);
    pi.getFormufle().getChamp("idBatiment_0").setLibelle("B&acirc;timent");
    pi.getFormufle().getChamp("idParquet_0").setLibelle("Parquet");
    pi.getFormufle().getChamp("qte_0").setLibelle("Quantit&eacute; vivante");
    pi.getFormufle().setColOrdre(new String[]{"idBatiment", "idParquet", "qte"});
    pi.preparerDataFormu();
    pi.getFormu().makeHtmlInsertTabIndex();
    pi.getFormufle().makeHtmlInsertTableauIndex();
%>
<div class="content-wrapper">
    <h1><%=pi.getTitre()%></h1>
    <form action="<%=pi.getLien()%>?but=apresMultiple.jsp" method="post">
        <%=pi.getFormu().getHtmlInsert()%>
        <%=pi.getFormufle().getHtmlTableauInsert()%>
        <input name="acte" type="hidden" value="insert">
        <input name="bute" type="hidden"
               value="ferme/placementcompartiment/placementcompartiment-fiche.jsp">
        <input name="classe" type="hidden"
               value="ferme.placementcompartiment.PlacementCompartiment">
        <input name="classefille" type="hidden"
               value="ferme.placementcompartiment.PlacementCompartimentDetail">
        <input name="nombreLigne" type="hidden" value="<%=nombreLignes%>">
        <input name="colonneMere" type="hidden" value="idMere">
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

<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,ferme.commandepoussin.ValeurCompartimentCommande" %>
<%
try {
    String idCommande = request.getParameter("idCommande");
    String[] entetes = {"idBatimentLib", "idParquetLib", "qteContenue", "prixUnitaire", "valeurCompartiment"};
    PageRecherche pr = new PageRecherche(new ValeurCompartimentCommande(), request,
        new String[]{}, new String[]{}, 20, entetes, entetes.length);
    pr.setUtilisateur((user.UserEJB) session.getValue("u"));
    pr.setLien((String) session.getValue("lien"));
    pr.setAWhere(" and idcommandepoussin='" + idCommande.replace("'", "''") + "'");
    pr.creerObjetPage(entetes, new String[]{"qteContenue", "valeurCompartiment"});
    pr.getTableau().setLibelleAffiche(new String[]{
        "B&acirc;timent", "Compartiment", "Nombre de poussins", "Co&ucirc;t unitaire (Ar)", "Valeur (Ar)"
    });
%>
<section class="content">
    <div class="box">
        <div class="box-header"><h3 class="box-title">Valeur des poussins par compartiment</h3></div>
        <div class="box-body"><%=pr.getTableau().getHtml()%></div>
    </div>
</section>
<%
} catch (Exception e) {
    e.printStackTrace();
%>
<script>alert('<%=e.getMessage()%>');</script>
<% } %>

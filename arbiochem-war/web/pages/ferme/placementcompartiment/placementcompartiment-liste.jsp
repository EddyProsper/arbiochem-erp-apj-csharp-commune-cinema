<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,ferme.placementcompartiment.PlacementCompartimentLib" %>
<%
try {
    String[] criteres = {"idReceptionSite", "idLotLib", "daty"};
    String[] intervalle = {"daty"};
    String[] colonnes = {"id", "idReceptionSite", "idLotLib", "daty", "qtePlacee", "etatLib"};
    PageRecherche pr = new PageRecherche(
        new PlacementCompartimentLib(), request, criteres, intervalle, 4,
        colonnes, colonnes.length
    );
    pr.setTitre("Placements en compartiment");
    pr.setUtilisateur((user.UserEJB) session.getValue("u"));
    pr.setLien((String) session.getValue("lien"));
    pr.setApres("ferme/placementcompartiment/placementcompartiment-liste.jsp");
    pr.creerObjetPage(colonnes, new String[]{"qtePlacee"});
    pr.getTableau().setLien(new String[]{
        pr.getLien() + "?but=ferme/placementcompartiment/placementcompartiment-fiche.jsp"
    });
    pr.getTableau().setColonneLien(new String[]{"id"});
    pr.getTableau().setAttLien(new String[]{"id"});
    pr.getTableau().setLibelleAffiche(new String[]{
        "ID", "R&eacute;ception site", "Lot", "Date", "Quantit&eacute; plac&eacute;e", "&Eacute;tat"
    });
%>
<div class="content-wrapper">
    <section class="content-header"><h1><%=pr.getTitre()%></h1></section>
    <section class="content">
        <form action="<%=pr.getLien()%>?but=<%=pr.getApres()%>" method="post">
            <%=pr.getFormu().getHtmlEnsemble()%>
        </form>
        <%=pr.getTableauRecap().getHtml()%>
        <br>
        <%=pr.getTableau().getHtml()%>
        <%=pr.getBasPage()%>
    </section>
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

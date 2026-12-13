<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,ferme.previsionzootechnique.VenteReproductriceLib" %>
<%
try {
    String[] criteres = {"idLotLib", "daty", "etatLib"};
    String[] intervalle = {"daty"};
    String[] colonnes = {"id", "idLotLib", "daty", "qte", "remarque", "etatLib"};
    PageRecherche pr = new PageRecherche(
        new VenteReproductriceLib(), request, criteres, intervalle, 4, colonnes, colonnes.length
    );
    pr.setTitre("Ventes de reproductrices");
    pr.setUtilisateur((user.UserEJB) session.getValue("u"));
    pr.setLien((String) session.getValue("lien"));
    pr.setApres("ferme/previsionzootechnique/ventereproductrice-liste.jsp");
    pr.creerObjetPage(colonnes, new String[]{"qte"});
    pr.getFormu().setAnotherButton(
        "<a class='btn btn-primary pull-right' " +
        "href='module.jsp?but=ferme/previsionzootechnique/ventereproductrice-saisie.jsp'>" +
        "Nouvelle vente</a> " +
        "<a class='btn btn-info pull-right' style='margin-right:8px' " +
        "href='module.jsp?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp'>" +
        "Calendrier</a>"
    );
    pr.getTableau().setLien(new String[]{
        pr.getLien() + "?but=ferme/previsionzootechnique/ventereproductrice-fiche.jsp"
    });
    pr.getTableau().setColonneLien(new String[]{"id"});
    pr.getTableau().setAttLien(new String[]{"id"});
    pr.getTableau().setLibelleAffiche(new String[]{
        "ID", "Lot", "Date", "Femelles vendues", "Remarque", "État"
    });
%>
<div class="content-wrapper">
    <section class="content-header">
        <h1><%=pr.getTitre()%></h1>
    </section>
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

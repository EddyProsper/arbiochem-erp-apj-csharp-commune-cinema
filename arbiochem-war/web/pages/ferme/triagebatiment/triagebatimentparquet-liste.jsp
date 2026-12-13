<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,ferme.triageBatiment.TriageBatimentParquetLib" %>
<%
try {
    String[] criteres = {"idLotLib", "idBatimentSourceLib", "idParquetSourceLib", "daty"};
    String[] intervalle = {"daty"};
    String[] colonnes = {
        "id", "idPlacement", "idLotLib", "daty",
        "idBatimentSourceLib", "idParquetSourceLib", "etatLib"
    };
    PageRecherche pr = new PageRecherche(
        new TriageBatimentParquetLib(), request, criteres, intervalle,
        4, colonnes, colonnes.length
    );
    pr.setTitre("Tris par sexe en compartiment");
    pr.setUtilisateur((user.UserEJB) session.getValue("u"));
    pr.setLien((String) session.getValue("lien"));
    pr.setApres("ferme/triagebatiment/triagebatimentparquet-liste.jsp");
    pr.creerObjetPage(colonnes, null);
    pr.getTableau().setLien(new String[]{
        pr.getLien() + "?but=ferme/triagebatiment/triagebatimentparquet-fiche.jsp"
    });
    pr.getTableau().setColonneLien(new String[]{"id"});
    pr.getTableau().setAttLien(new String[]{"id"});
    pr.getTableau().setLibelleAffiche(new String[]{
        "ID", "Placement", "Lot", "Date", "B&acirc;timent source",
        "Parquet source", "&Eacute;tat"
    });
%>
<div class="content-wrapper">
    <section class="content-header"><h1><%=pr.getTitre()%></h1></section>
    <section class="content">
        <form action="<%=pr.getLien()%>?but=<%=pr.getApres()%>" method="post">
            <%=pr.getFormu().getHtmlEnsemble()%>
        </form>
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

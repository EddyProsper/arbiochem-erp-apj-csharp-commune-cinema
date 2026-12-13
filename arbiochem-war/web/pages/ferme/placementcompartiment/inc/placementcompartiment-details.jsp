<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,ferme.placementcompartiment.PlacementCompartimentDetailLib" %>
<%
try {
    String[] colonnes = {"idBatimentLib", "idParquetLib", "qte"};
    PageRecherche pr = new PageRecherche(
        new PlacementCompartimentDetailLib(), request,
        new String[]{}, new String[]{}, 4, colonnes, colonnes.length
    );
    pr.setUtilisateur((user.UserEJB) session.getValue("u"));
    pr.setLien((String) session.getValue("lien"));
    pr.setAWhere(" and idmere='" + request.getParameter("id") + "'");
    pr.creerObjetPage(colonnes, new String[]{"qte"});
    pr.getTableau().setLibelleAffiche(new String[]{
        "B&acirc;timent", "Parquet", "Quantit&eacute;"
    });
%>
<div class="box-body"><%=pr.getTableau().getHtml()%></div>
<%
} catch (Exception e) {
    e.printStackTrace();
}
%>

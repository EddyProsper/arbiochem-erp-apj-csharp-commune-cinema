<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,ferme.triageBatiment.TriageBatimentParquetDetailLib" %>
<%
try {
    String[] colonnes = {
        "idSexeLib", "sante", "santeLib", "qte",
        "idBatimentDestinationLib", "idParquetDestinationLib"
    };
    PageRecherche pr = new PageRecherche(
        new TriageBatimentParquetDetailLib(), request,
        new String[]{}, new String[]{}, 4, colonnes, colonnes.length
    );
    pr.setUtilisateur((user.UserEJB) session.getValue("u"));
    pr.setLien((String) session.getValue("lien"));
    pr.setAWhere(" and idmere='" + request.getParameter("id") + "'");
    pr.creerObjetPage(colonnes, new String[]{"qte"});
    pr.getTableau().setLibelleAffiche(new String[]{
        "Sexe", "Sant&eacute; (1-10)", "Cat&eacute;gorie sant&eacute;",
        "Quantit&eacute;", "B&acirc;timent destination", "Parquet destination"
    });
%>
<div class="box-body"><%=pr.getTableau().getHtml()%></div>
<%
} catch (Exception e) {
    e.printStackTrace();
}
%>

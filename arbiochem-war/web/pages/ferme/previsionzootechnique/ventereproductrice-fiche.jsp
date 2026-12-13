<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageConsulte,ferme.previsionzootechnique.VenteReproductriceLib,utilitaire.ConstanteEtat" %>
<%
try {
    String lien = (String) session.getValue("lien");
    PageConsulte pc = new PageConsulte(
        new VenteReproductriceLib(), request, (user.UserEJB) session.getValue("u")
    );
    pc.setTitre("Vente de reproductrices");
    pc.getChampByName("etat").setVisible(false);
    pc.getChampByName("qte").setLibelle("Nombre de femelles vendues");
    pc.setOrdre(new String[]{"id", "idLotLib", "daty", "qte", "remarque", "etatLib"});

    VenteReproductriceLib b = (VenteReproductriceLib) pc.getBase();
    String id = b.getId();
    String pageActuel = "ferme/previsionzootechnique/ventereproductrice-fiche.jsp";
    String classe = "ferme.previsionzootechnique.VenteReproductrice";
%>
<div class="content-wrapper">
    <h1><%=pc.getTitre()%></h1>
    <div class="box">
        <div class="box-body">
            <%=pc.getHtml()%>
            <div class="box-footer">
                <% if (b.getEtat() < ConstanteEtat.getEtatValider()) { %>
                    <a class="btn btn-primary pull-right"
                       href="<%=lien%>?but=apresTarif.jsp&id=<%=id%>&acte=valider&bute=<%=pageActuel%>&classe=<%=classe%>">
                        Valider
                    </a>
                <% } %>
                <a class="btn btn-info"
                   href="<%=lien%>?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp">
                    Voir le calendrier
                </a>
            </div>
        </div>
    </div>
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

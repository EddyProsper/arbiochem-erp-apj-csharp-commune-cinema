<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageConsulte,ferme.placementcompartiment.PlacementCompartimentLib,utilitaire.ConstanteEtat" %>
<%
try {
    String lien = (String) session.getValue("lien");
    PageConsulte pc = new PageConsulte(
        new PlacementCompartimentLib(), request, (user.UserEJB) session.getValue("u")
    );
    pc.setTitre("Placement en compartiment");
    pc.getChampByName("etat").setVisible(false);
    pc.setOrdre(new String[]{
        "id", "idReceptionSite", "idLotLib", "daty", "qtePlacee", "etatLib"
    });
    PlacementCompartimentLib base = (PlacementCompartimentLib) pc.getBase();
    String id = base.getId();
    String pageActuel = "ferme/placementcompartiment/placementcompartiment-fiche.jsp";
    String classe = "ferme.placementcompartiment.PlacementCompartiment";
%>
<div class="content-wrapper">
    <h1>
        <a href="<%=lien%>?but=ferme/placementcompartiment/placementcompartiment-liste.jsp">
            <i class="fa fa-angle-left"></i>
        </a>
        <%=pc.getTitre()%>
    </h1>
    <div class="row m-0">
        <div class="col-md-3"></div>
        <div class="col-md-6">
            <div class="box-fiche">
                <div class="box">
                    <div class="box-body">
                        <%=pc.getHtml()%>
                        <div class="box-footer">
                            <% if (base.getEtat() < ConstanteEtat.getEtatValider()) { %>
                                <a class="btn btn-primary pull-right"
                                   href="<%=lien%>?but=apresTarif.jsp&id=<%=id%>&acte=valider&bute=<%=pageActuel%>&classe=<%=classe%>">
                                    Valider
                                </a>
                            <% } else { %>
                                <a class="btn btn-primary pull-right"
                                   href="<%=lien%>?but=ferme/triagebatiment/triagebatimentparquet-saisie.jsp&idPlacement=<%=id%>">
                                    Trier dans un compartiment
                                </a>
                            <% } %>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
    <jsp:include page="inc/placementcompartiment-details.jsp">
        <jsp:param name="id" value="<%=id%>"/>
    </jsp:include>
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

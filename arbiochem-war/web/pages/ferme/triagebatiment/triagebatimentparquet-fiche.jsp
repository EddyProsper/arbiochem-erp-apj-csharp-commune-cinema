<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageConsulte,ferme.triageBatiment.TriageBatimentParquetLib,utilitaire.ConstanteEtat" %>
<%
    try {
        String lien = (String) session.getValue("lien");
        PageConsulte pageConsulte = new PageConsulte(
            new TriageBatimentParquetLib(), request, (user.UserEJB) session.getValue("u")
        );
        pageConsulte.setTitre("Tri des poussins dans un compartiment");
        pageConsulte.getChampByName("etat").setVisible(false);
        pageConsulte.setOrdre(new String[]{
            "id", "idPlacement", "idLotLib", "daty",
            "idBatimentSourceLib", "idParquetSourceLib", "etatLib"
        });

        TriageBatimentParquetLib triage = (TriageBatimentParquetLib) pageConsulte.getBase();
        String id = triage.getId();
        String pageActuel = "ferme/triagebatiment/triagebatimentparquet-fiche.jsp";
        String classe = "ferme.triageBatiment.TriageBatimentParquet";
%>
<div class="content-wrapper">
    <h1>
        <a href="<%= lien %>?but=ferme/triagebatiment/triagebatimentparquet-liste.jsp">
            <i class="fa fa-angle-left"></i>
        </a>
        <%= pageConsulte.getTitre() %>
    </h1>
    <div class="row m-0">
        <div class="col-md-3"></div>
        <div class="col-md-6">
            <div class="box-fiche">
                <div class="box">
                    <div class="box-body">
                        <%= pageConsulte.getHtml() %>
                        <div class="box-footer">
                            <% if (triage.getEtat() < ConstanteEtat.getEtatValider()) { %>
                            <a class="btn btn-primary pull-right"
                               href="<%= lien %>?but=apresTarif.jsp&id=<%= id %>&acte=valider&bute=<%= pageActuel %>&classe=<%= classe %>">
                                Valider
                            </a>
                            <% } %>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
    <jsp:include page="inc/triagebatimentparquet-det.jsp">
        <jsp:param name="id" value="<%= id %>"/>
    </jsp:include>
</div>
<%
    } catch (Exception e) {
        e.printStackTrace();
%>
<script>
    alert('<%= e.getMessage() %>');
    history.back();
</script>
<%
    }
%>

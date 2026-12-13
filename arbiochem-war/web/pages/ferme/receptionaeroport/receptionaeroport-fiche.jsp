<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageConsulte,
                 ferme.receptionaeroport.ReceptionPoussinAeroportLib,
                 utilitaire.ConstanteEtat" %>
<%
try {
    String lien = (String) session.getValue("lien");

    PageConsulte pc = new PageConsulte(
        new ReceptionPoussinAeroportLib(),
        request,
        (user.UserEJB) session.getValue("u")
    );

    pc.setTitre("R&eacute;ception &agrave; l'a&eacute;roport");
    pc.getChampByName("etat").setVisible(false);
    pc.getChampByName("qteMorte").setLibelle("Nombre de morts &agrave; l'a&eacute;roport");
    pc.setOrdre(new String[]{
        "id",
        "idCommandePoussin",
        "idLotLib",
        "daty",
        "qteTheorique",
        "qteRecus",
        "qteMorte",
        "heureDepart",
        "heureArrive",
        "remarque",
        "etatLib"
    });

    ReceptionPoussinAeroportLib b = (ReceptionPoussinAeroportLib) pc.getBase();
    String id = b.getId(),
           pageActuel = "ferme/receptionaeroport/receptionaeroport-fiche.jsp",
           classe = "ferme.receptionaeroport.ReceptionPoussinAeroport";
%>

<div class="content-wrapper">
    <h1>
        <a href="<%=lien%>?but=ferme/receptionaeroport/receptionaeroport-liste.jsp">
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
                            <% if (b.getEtat() < ConstanteEtat.getEtatValider()) { %>

                                <a class="btn btn-primary pull-right"
                                   href="<%=lien%>?but=apresTarif.jsp&id=<%=id%>&acte=valider&bute=<%=pageActuel%>&classe=<%=classe%>">
                                    Valider
                                </a>

                                <a class="btn btn-secondary pull-right"
                                   href="<%=lien%>?but=ferme/receptionaeroport/receptionaeroport-saisie.jsp&acte=update&id=<%=id%>">
                                    Modifier
                                </a>

                            <% } else { %>

                                <a class="btn btn-primary pull-right"
                                   href="<%=lien%>?but=ferme/receptionsite/receptionsite-saisie.jsp&idReceptionAeroport=<%=id%>">
                                    R&eacute;ception site / tokotany
                                </a>

                            <% } %>
                        </div>

                    </div>
                </div>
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
<%
}
%>

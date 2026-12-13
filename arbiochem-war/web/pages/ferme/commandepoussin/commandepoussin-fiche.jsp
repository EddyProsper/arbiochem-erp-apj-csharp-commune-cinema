<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageConsulte,
                 ferme.commandepoussin.CommandePoussinLib,
                 utilitaire.ConstanteEtat" %>
<%-- Le calcul des valeurs par compartiment est fourni par l'inclusion en bas de fiche. --%>
<%
try {
    String lien = (String) session.getValue("lien");

    PageConsulte pc = new PageConsulte(
        new CommandePoussinLib(),
        request,
        (user.UserEJB) session.getValue("u")
    );

    pc.setTitre("Commande de poussins");
    pc.getChampByName("etat").setVisible(false);
    pc.getChampByName("qteMorteAeroport").setLibelle("Nombre de morts &agrave; l'a&eacute;roport");
    pc.setOrdre(new String[]{
        "id",
        "daty",
        "idFournisseurLib",
        "idSoucheLib",
        "qteCommande",
        "prixUnitaire",
        "montantCommande",
        "qteMorteAeroport",
        "idLotLib",
        "remarque",
        "etatLib"
    });

    CommandePoussinLib b = (CommandePoussinLib) pc.getBase();
    String id = b.getId();
    String pageActuel = "ferme/commandepoussin/commandepoussin-fiche.jsp";
    String classe = "ferme.commandepoussin.CommandePoussin";
%>

<div class="content-wrapper">
    <h1>
        <a href="<%=lien%>?but=ferme/commandepoussin/commandepoussin-liste.jsp">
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
                            <form action="<%=lien%>?but=ferme/commandepoussin/poussin-test-actions.jsp" method="post" style="display:inline"
                                  onsubmit="return confirm('Supprimer cette commande et TOUTE sa chaîne poussins ? Cette action est irréversible.');">
                                <input type="hidden" name="actionTest" value="supprimerChaine">
                                <input type="hidden" name="idCommande" value="<%=id%>">
                                <button type="submit" class="btn btn-danger pull-left">Supprimer toute la cha&icirc;ne</button>
                            </form>
                            <% if (b.getEtat() < ConstanteEtat.getEtatValider()) { %>

                                <a class="btn btn-primary pull-right"
                                   href="<%=lien%>?but=apresTarif.jsp&id=<%=id%>&acte=valider&bute=<%=pageActuel%>&classe=<%=classe%>">
                                    Valider
                                </a>

                                <a class="btn btn-secondary pull-right"
                                   href="<%=lien%>?but=ferme/commandepoussin/commandepoussin-saisie.jsp&acte=update&id=<%=id%>">
                                    Modifier
                                </a>

                            <% } else { %>

                                <a class="btn btn-primary pull-right"
                                   href="<%=lien%>?but=ferme/receptionaeroport/receptionaeroport-saisie.jsp&idCommandePoussin=<%=id%>">
                                    R&eacute;ception &agrave; l'a&eacute;roport
                                </a>

                            <% } %>
                        </div>

                    </div>
                </div>
            </div>
        </div>
    </div>

<jsp:include page="inc/valeur-compartiments.jsp">
    <jsp:param name="idCommande" value="<%=id%>"/>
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
<%
}
%>

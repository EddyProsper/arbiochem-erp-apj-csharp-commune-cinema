<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,
ferme.receptionaeroport.ReceptionPoussinAeroportLib" %>
<%
    try {
        String[] c = {"idCommandePoussin", "idLotLib", "daty"},
        i = {"daty"},
        h = {"id", "idCommandePoussin", "idLotLib", "daty", "qteTheorique", "qteRecus", "qteMorte", "etatLib"};
        
        PageRecherche pr = new PageRecherche(
        new ReceptionPoussinAeroportLib(),
        request,
        c,
        i,
        4,
        h,
        h.length
        );
        
        pr.setTitre("R&eacute;ceptions &agrave; l'a&eacute;roport");
        pr.setUtilisateur((user.UserEJB) session.getValue("u"));
        pr.setLien((String) session.getValue("lien"));
        pr.setApres("ferme/receptionaeroport/receptionaeroport-liste.jsp");
        pr.creerObjetPage(h, new String[]{"qteTheorique", "qteRecus", "qteMorte"});
        
        pr.getFormu().setAnotherButton(
        "<a class='btn btn-primary pull-right' href='module.jsp?but=ferme/receptionaeroport/receptionaeroport-saisie.jsp'>Nouvelle r&eacute;ception</a>"
        );
        
        pr.getTableau().setLien(new String[]{
            pr.getLien() + "?but=ferme/receptionaeroport/receptionaeroport-fiche.jsp"
        });
        pr.getTableau().setColonneLien(new String[]{"id"});
        pr.getTableau().setAttLien(new String[]{"id"});
        pr.getTableau().setLibelleAffiche(new String[]{
            "ID",
            "Commande",
            "Lot",
            "Date",
            "Th&eacute;orique",
            "R&eacute;elle",
            "Morts &agrave; l'a&eacute;roport",
            "&Eacute;tat"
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
    <%
    }
%>

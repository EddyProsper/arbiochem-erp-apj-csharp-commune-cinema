<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.PageRecherche,
ferme.commandepoussin.CommandePoussinLib" %>
<%
    try {
        CommandePoussinLib o = new CommandePoussinLib();
        
        String[] c = {"idFournisseurLib", "idSoucheLib", "idLotLib", "daty"},
        i = {"daty"},
        h = {"id", "daty", "idFournisseurLib", "idSoucheLib", "qteCommande", "prixUnitaire", "montantCommande", "idLotLib", "etatLib"};
        
        PageRecherche pr = new PageRecherche(o, request, c, i, 4, h, h.length);
        pr.setTitre("Commandes de poussins");
        pr.setUtilisateur((user.UserEJB) session.getValue("u"));
        pr.setLien((String) session.getValue("lien"));
        pr.setApres("ferme/commandepoussin/commandepoussin-liste.jsp");
        pr.creerObjetPage(h, new String[]{"qteCommande", "prixUnitaire", "montantCommande"});
        
        pr.getFormu().setAnotherButton(
        "<a class='btn btn-primary pull-right' href='module.jsp?but=ferme/commandepoussin/commandepoussin-saisie.jsp'>Nouvelle commande</a>"
        );
        
        pr.getTableau().setLien(new String[]{
            pr.getLien() + "?but=ferme/commandepoussin/commandepoussin-fiche.jsp"
        });
        pr.getTableau().setColonneLien(new String[]{"id"});
        pr.getTableau().setAttLien(new String[]{"id"});
        pr.getTableau().setLibelleAffiche(new String[]{
            "ID",
            "Date",
            "Fournisseur",
            "Souche",
            "Quantit&eacute;",
            "Prix unitaire (Ar)",
            "Valeur totale (Ar)",
            "Lot",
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

            <form action="<%=pr.getLien()%>?but=ferme/commandepoussin/poussin-test-actions.jsp"
                method="post"
                onsubmit="return confirm('Vider les anciennes occupations des parquets ? Les bâtiments et parquets seront conservés.');">
                <input type="hidden" name="actionTest" value="viderOccupations">
                <button type="submit" class="btn btn-warning">
                    Vider les occupations initiales des parquets
                </button>
            </form>

            <br>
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

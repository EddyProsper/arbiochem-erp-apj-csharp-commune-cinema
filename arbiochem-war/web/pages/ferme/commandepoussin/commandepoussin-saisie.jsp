<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="affichage.*,
user.UserEJB,
ferme.commandepoussin.*,
ferme.configuration.Souche,
ferme.lot.Lot,
faturefournisseur.Fournisseur" %>
<%
    try {
        UserEJB u = (UserEJB) session.getValue("u");
        CommandePoussin o = new CommandePoussin();
        
        PageInsert pi = new PageInsert(o, request, u);
        pi.setLien((String) session.getValue("lien"));
        pi.setTitre("Saisie d'une commande de poussins");
        
        pi.getFormu().getChamp("etat").setVisible(false);
        
        Liste[] ls = {
            new Liste("idFournisseur", new Fournisseur(), "nom", "id"),
            new Liste("idSouche", new Souche(), "val", "id"),
            new Liste("idLot", new Lot(), "nomLot", "id")
        };
        pi.getFormu().changerEnChamp(ls);
        
        pi.getFormu().getChamp("daty").setLibelle("Date");
        pi.getFormu().getChamp("idFournisseur").setLibelle("Fournisseur");
        pi.getFormu().getChamp("idSouche").setLibelle("Souche");
        pi.getFormu().getChamp("qteCommande").setLibelle("Quantit&eacute; command&eacute;e");
        pi.getFormu().getChamp("qteCommande").setAutre("oninput=\"calculerMontantCommande()\"");
        pi.getFormu().getChamp("prixUnitaire").setLibelle("Prix unitaire (Ar)");
        pi.getFormu().getChamp("prixUnitaire").setAutre("oninput=\"calculerMontantCommande()\"");
        pi.getFormu().getChamp("montantCommande").setLibelle("Valeur totale calcul&eacute;e (Ar)");
        pi.getFormu().getChamp("montantCommande").setAutre("readonly");
        pi.getFormu().getChamp("idLot").setLibelle("Lot");
        
        pi.getFormu().setOrdre(new String[]{
            "daty",
            "idFournisseur",
            "idSouche",
            "qteCommande",
            "prixUnitaire",
            "montantCommande",
            "idLot",
            "remarque"
        });
        
        if ("update".equalsIgnoreCase(request.getParameter("acte")))
        pi.setTitre("Modification de la commande");
        
        pi.preparerDataFormu();
        pi.getFormu().makeHtmlInsertTabIndex();
    %>

    <div class="content-wrapper">
        <h1><%=pi.getTitre()%></h1>

        <form action="<%=pi.getLien()%>?but=apresTarif.jsp" method="post">
            <%=pi.getFormu().getHtmlInsert()%>
            <%=pi.getHtmlAddOnPopup()%>

            <input name="acte" type="hidden" value="insert">
            <input name="bute" type="hidden" value="ferme/commandepoussin/commandepoussin-fiche.jsp">
            <input name="classe" type="hidden" value="ferme.commandepoussin.CommandePoussin">
            <input name="nomtable" type="hidden" value="COMMANDEPOUSSIN">
        </form>
    </div>

    <script>
        function calculerMontantCommande() {
            var qte = parseFloat((document.getElementById('qteCommande').value || '0').replace(',', '.')) || 0;
            var pu = parseFloat((document.getElementById('prixUnitaire').value || '0').replace(',', '.')) || 0;
            document.getElementById('montantCommande').value = (qte * pu).toFixed(2);
        }
        calculerMontantCommande();
    </script>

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

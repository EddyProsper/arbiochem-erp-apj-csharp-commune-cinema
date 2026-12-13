<%@ page contentType="text/html" pageEncoding="UTF-8" %>
<%@ page import="avoir.CreditAvoirClient" %>
<%@ page import="java.sql.Connection" %>
<%@ page import="java.sql.PreparedStatement" %>
<%@ page import="java.sql.ResultSet" %>
<%@ page import="java.math.BigDecimal" %>
<%@ page import="utilitaire.UtilDB" %>
<%@ page import="user.UserEJB" %>
<%
    UserEJB utilisateurAvoir = (UserEJB) session.getAttribute("u");
    String lienAvoir = (String) session.getAttribute("lien");
    String idVenteAvoir = request.getParameter("idvente");
    if (utilisateurAvoir == null || idVenteAvoir == null || idVenteAvoir.trim().isEmpty()) {
        throw new Exception("Connexion et facture requises.");
    }
    String clientAvoir;
    BigDecimal totalFactureAvoir;
    BigDecimal dejaPayeAvoir;
    BigDecimal resteFactureAvoir;
    BigDecimal plafondAvoirFacture;
    java.util.List<CreditAvoirClient.Solde> avoirsDisponibles;
    try (Connection connexionAvoir = new UtilDB().GetConn();
         PreparedStatement factureAvoir = connexionAvoir.prepareStatement(
                 "SELECT IDCLIENT,MONTANTTTCAR,MONTANTPAYE,MONTANTRESTE "
                         + "FROM VENTE_CPL_SANSAVOIR WHERE ID=? AND ETAT>=11")) {
        factureAvoir.setString(1, idVenteAvoir);
        try (ResultSet ligneFacture = factureAvoir.executeQuery()) {
            if (!ligneFacture.next()) throw new Exception("Facture validée introuvable.");
            clientAvoir = ligneFacture.getString(1);
            totalFactureAvoir = ligneFacture.getBigDecimal(2);
            dejaPayeAvoir = ligneFacture.getBigDecimal(3);
            resteFactureAvoir = ligneFacture.getBigDecimal(4);
        }
        avoirsDisponibles = CreditAvoirClient.disponibles(connexionAvoir, clientAvoir);
        plafondAvoirFacture = CreditAvoirClient.plafondFacture(connexionAvoir, idVenteAvoir);
    }
%>
<div class="content-wrapper">
    <h1>Payer la facture <%= idVenteAvoir %> par avoir</h1>
    <div class="box box-primary">
        <div class="box-body">
            <p>Client : <strong><%= clientAvoir %></strong></p>
            <p>Montant TTC : <strong><%= totalFactureAvoir %> Ar</strong> —
                Déjà payé : <strong><%= dejaPayeAvoir %> Ar</strong> —
                Reste à payer : <strong><%= resteFactureAvoir %> Ar</strong></p>
            <p>Maximum encore utilisable par avoir sur cette facture :
                <strong><%= plafondAvoirFacture %> Ar</strong></p>
            <% if (resteFactureAvoir.signum() <= 0) { %>
                <div class="alert alert-info">Cette facture est déjà soldée.</div>
            <% } else if (plafondAvoirFacture.signum() <= 0) { %>
                <div class="alert alert-info">Le plafond d'utilisation de l'avoir est atteint pour cette facture.</div>
            <% } else if (avoirsDisponibles.isEmpty()) { %>
                <div class="alert alert-warning">Aucun avoir validé et disponible pour ce client.</div>
            <% } else { %>
                <form action="<%= lienAvoir %>?but=vente/apres-paiement.jsp" method="post">
                    <div class="row">
                        <div class="col-md-5 form-group">
                            <label for="id1">Avoir disponible</label>
                            <select class="form-control" id="id1" name="id1" required>
                                <% for (CreditAvoirClient.Solde disponible : avoirsDisponibles) { %>
                                    <option value="<%= disponible.id %>"
                                            data-solde="<%= disponible.disponible %>">
                                        <%= disponible.id %> — <%= disponible.disponible %> Ar
                                    </option>
                                <% } %>
                            </select>
                        </div>
                        <div class="col-md-3 form-group">
                            <label for="montant">Montant à utiliser (Ar)</label>
                            <input class="form-control" id="montant" name="montant"
                                   type="number" min="0.01" max="<%= plafondAvoirFacture.min(resteFactureAvoir) %>"
                                   step="0.01" required>
                        </div>
                        <div class="col-md-4 form-group">
                            <label>Après imputation</label>
                            <p id="apercuAvoir" class="form-control-static"></p>
                        </div>
                    </div>
                    <input type="hidden" name="id2" value="<%= idVenteAvoir %>">
                    <input type="hidden" name="acte" value="paiement_facture">
                    <input type="hidden" name="bute" value="vente/vente-arbiochem-fiche.jsp">
                    <button class="btn btn-primary" type="submit">Imputer l'avoir</button>
                    <a class="btn btn-default"
                       href="<%= lienAvoir %>?but=vente/vente-arbiochem-fiche.jsp&id=<%= idVenteAvoir %>">Retour</a>
                </form>
            <% } %>
        </div>
    </div>
</div>
<script>
(function () {
    var choix = document.getElementById('id1');
    var montant = document.getElementById('montant');
    var apercu = document.getElementById('apercuAvoir');
    var reste = <%= resteFactureAvoir %>;
    var plafond = <%= plafondAvoirFacture %>;
    if (!choix || !montant) return;
    function actualiser() {
        var solde = Number(choix.options[choix.selectedIndex].getAttribute('data-solde'));
        var demande = Number(montant.value);
        var impute = Math.max(0, Math.min(demande, solde, reste, plafond));
        apercu.textContent = 'Avoir utilisé : ' + impute.toLocaleString('fr-FR')
            + ' Ar ; reste facture : ' + (reste - impute).toLocaleString('fr-FR') + ' Ar';
    }
    choix.addEventListener('change', actualiser);
    montant.addEventListener('input', actualiser);
    actualiser();
}());
</script>

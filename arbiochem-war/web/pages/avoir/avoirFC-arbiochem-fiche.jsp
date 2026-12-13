<%-- 
    Document   : avoirFC-fiche
    Created on : 2 août 2024, 15:56:27
    Author     : randr
--%>


<%@page import="avoir.AvoirFCLib"%>
<%@page import="avoir.CreditAvoirClient"%>
<%@page import="java.sql.Connection"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.math.BigDecimal"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@ page import="user.*" %>
<%@ page import="bean.*" %>
<%@ page import="utilitaire.*" %>
<%@ page import="affichage.*" %>
<%@page import="java.util.Map"%>
<%@page import="java.util.HashMap"%>

<%
		 try{
    UserEJB u = (user.UserEJB)session.getValue("u");
    String lien = (String) session.getValue("lien");
    AvoirFCLib avoir = new AvoirFCLib();
    avoir.setNomTable("avoirfclib_cpl");
    PageConsulte pc = new PageConsulte(avoir, request, u);
    pc.setTitre("Fiche de facture d'avoir");
    String pageActuel = "avoir/avoirFC-arbiochem-fiche.jsp";
    avoir =(AvoirFCLib) pc.getBase();
    String id=pc.getBase().getTuppleID();
    CreditAvoirClient.Solde creditAvoir;
    try (Connection connexionCredit = new UtilDB().GetConn()) {
        creditAvoir = CreditAvoirClient.solde(connexionCredit, id);
    }
    pc.getChampByName("id").setLibelle("Id");
    pc.getChampByName("idMagasinLib").setLibelle("Magasin");
    pc.getChampByName("idVente").setLibelle(" R&eacute;f&eacute;rence Vente");
    pc.getChampByName("idVente").setLien(lien+"?but=vente/vente-arbiochem-fiche.jsp", "id=");
    pc.getChampByName("idVenteLib").setVisible(false);
    pc.getChampByName("idCategorieLib").setLibelle("Cat&eacute;gorie");
    pc.getChampByName("idMotifLib").setLibelle("Motif");
    pc.getChampByName("compte").setLibelle("Compte de Tiers");
//    pc.getChampByName("idtypeavoirlib").setLibelle("Type");
     pc.getChampByName("idDevise").setLibelle("Devise");
    pc.getChampByName("montantHT").setLibelle("Montant HT");
    pc.getChampByName("montantTVA").setLibelle("Montant TVA"); 
    pc.getChampByName("montantTTC").setLibelle("Montant TTC"); 
    pc.getChampByName("montantHTAr").setLibelle("Montant HT en Ar");
    pc.getChampByName("montantTVAAr").setLibelle("Montant TVA  en Ar");
    pc.getChampByName("montantTTCAr").setLibelle("Montant TTC en Ar");
    pc.getChampByName("resteapayer").setVisible(false);
    pc.getChampByName("resteapayerar").setVisible(false);
             pc.getChampByName("numfact").setLibelle("Num&eacute;ro facture");
             pc.getChampByName("designation").setLibelle("D&eacute;signation");
             pc.getChampByName("typeavoir").setLibelle("Type");
             pc.getChampByName("clientlib").setLibelle("Client");
             pc.getChampByName("idorigine").setLibelle("Origine");
    pc.getChampByName("daty").setLibelle("Date");
    pc.getChampByName("etat").setLibelle("&Eacute;tat");

    pc.getChampByName("idMagasin").setVisible(false);
    //pc.getChampByName("idOrigine").setVisible(false);
    pc.getChampByName("idClient").setVisible(false);
    pc.getChampByName("idMotif").setVisible(false);
    pc.getChampByName("idCategorie").setVisible(false);
    pc.getChampByName("tauxdechange").setVisible(false);
    
    String pageModif = "avoir/avoirFC-arbiochem-saisie.jsp";
    String classe = "avoir.AvoirFC";
    
    Onglet onglet = new Onglet("page1");
    onglet.setDossier("inc");
    Map<String, String> map = new HashMap<String, String>();
    map.put("avoirfc-details", "");
    if(avoir.getEtat() >= ConstanteEtat.getEtatValider()) {
        map.put("ecriture-detail", "");
        map.put("encaissement-vise-liste", "");
    }
    String tab = request.getParameter("tab");
    if (tab == null) {
        tab = "avoirfc-details";
    }
    map.put(tab, "active");
    tab = "inc/" + tab + ".jsp";
%>

<div class="content-wrapper">
    <h1 class="box-title"><%=pc.getTitre()%></h1>
    <div class="row m-0">
        <div class="col-md-12 mb-5">
            <div class="box-fiche">
                <div class="box">
                    <div class="box-body">
                        <%
                            out.println(pc.getHtml());
                        %>
                        <div class="row" style="margin: 10px 0;">
                            <div class="col-md-3"><strong>Montant total</strong><br><%= creditAvoir.total %> Ar</div>
                            <div class="col-md-3"><strong>Utilisé sur factures</strong><br><%= creditAvoir.utilise %> Ar</div>
                            <div class="col-md-3"><strong>Remboursé</strong><br><%= creditAvoir.rembourse %> Ar</div>
                            <div class="col-md-3"><strong>Solde disponible</strong><br><%= creditAvoir.disponible %> Ar</div>
                        </div>
                        <p style="margin-left: 15px;">
                            <strong>État du crédit :</strong>
                            <% if (creditAvoir.etat == 0) { %>Annulé
                            <% } else if (creditAvoir.etat < 11) { %>En attente
                            <% } else if (creditAvoir.disponible.signum() == 0
                                    && creditAvoir.utilise.signum() == 0
                                    && creditAvoir.rembourse.signum() == 0) { %>Aucun crédit mobilisable : dette de la facture d'origine ou plafond de correction atteint
                            <% } else if (creditAvoir.disponible.signum() == 0) { %>Épuisé
                            <% } else if (creditAvoir.utilise.signum() > 0 || creditAvoir.rembourse.signum() > 0) { %>Partiellement utilisé
                            <% } else { %>Disponible<% } %>
                        </p>
                        <div class="box-footer">
                            <% if(avoir.getEtat() ==1) { %>
                              <a  class="btn btn-danger pull-left"  href="<%= lien + "?but=apresTarif.jsp&id=" + id+"&acte=annuler&bute=avoir/avoirFC-fiche.jsp&classe="+classe %>" style="margin-right: 10px !important">Annuler</a>
                                <a class="btn btn-primary pull-right" href="<%= (String) session.getValue("lien") + "?but=apresTarif.jsp&acte=valider&id=" + request.getParameter("id") + "&bute=avoir/avoirFC-arbiochem-fiche.jsp&classe=" + classe %> " style="margin-right: 10px">Viser</a>
                                 <a class="btn btn-secondary pull-right"  href="<%= lien + "?but="+ pageModif +"&acte=update&id=" + id%>" style="margin-right: 10px">Modifier</a>
                            <% } %>
                           
                            <% if(avoir.getEtat()>= 11 && creditAvoir.disponible.signum() > 0) { %>
                            <a class="btn btn-secondary pull-right" href="<%= (String) session.getValue("lien") + "?but=caisse/mvt/mvtCaisse-saisie-entree-avoir.jsp&idOrigine=" + avoir.getId()%> " style="margin-right: 10px">D&eacute;caisser</a>
                            <a class="btn btn-secondary pull-right" href="<%= (String) session.getValue("lien") + "?but=avoir/apres-generation-avoir.jsp&acte=sortieStock&bute=avoir/avoirFC-fiche.jsp&id=" + avoir.getId()%> " style="margin-right: 10px">Sortie de stock</a>
                            <% } %>
                            <% if(avoir.getEtat()== 11 && avoir.getResteapayer() == avoir.getMontantTTCAr()) { %>
                                <a class="btn btn-danger pull-left"  href="<%= (String) session.getValue("lien") + "?but=apresTarif.jsp&acte=annulerVisa&id=" + request.getParameter("id") + "&bute=avoir/avoirFC-fiche.jsp&classe=" + classe %>" >Annuler Visa</a>
                            <% } %>
                             <a class="btn btn-tertiary pull-right"  href="${pageContext.request.contextPath}/ExportPDF?action=fiche_vente_nouveau_avoir&id=<%=request.getParameter("id")%>" style="margin-right: 10px">Imprimer</a>
                               
                        </div>

                    </div>
                </div>
            </div>
        </div>
    </div>
    <div class="row m-0">
        <div class="col-md-12 ">
            <div class="nav-tabs-custom">
                <ul class="nav nav-tabs">
                    <!-- a modifier -->
                    <li class="<%=map.get("avoirfc-details")%>"><a href="<%= lien%>?but=<%= pageActuel%>&id=<%= id%>&tab=avoirfc-details">D&eacute;tails</a></li>
                    <% if(avoir.getEtat() > 0) { %>
                        <li class="<%=map.get("ecriture-detail")%>"><a href="<%= lien%>?but=<%= pageActuel%>&id=<%= id%>&tab=ecriture-detail">&Eacute;critures</a></li>
                        <li class="<%=map.get("encaissement-vise-liste")%>"><a href="<%= lien%>?but=<%= pageActuel%>&id=<%= id%>&tab=encaissement-vise-liste">Paiement</a></li>
                    <% } %>
                </ul>
                <div class="tab-content">       
                    <jsp:include page="<%= tab%>" >
                        <jsp:param name="idmere" value="<%= id%>" />
                    </jsp:include>
                </div>
            </div>
        </div>
    </div>
    <div class="box box-primary" style="margin: 15px 0;">
        <div class="box-header"><h3 class="box-title">Historique des utilisations et remboursements</h3></div>
        <div class="box-body table-responsive">
            <table class="table table-bordered table-striped">
                <thead><tr><th>Date</th><th>Facture</th><th>Opération</th><th>Montant (Ar)</th><th>Solde après opération (Ar)</th></tr></thead>
                <tbody>
                <%
                    BigDecimal historiqueReste = creditAvoir.disponible.add(creditAvoir.utilise).add(creditAvoir.rembourse);
                    try (Connection connexionHistorique = new UtilDB().GetConn();
                         PreparedStatement historique = connexionHistorique.prepareStatement(
                                 "SELECT ID2,MONTANT,DATY FROM LIAISONPAIEMENT "
                                         + "WHERE ID1=? AND ETAT>=11 ORDER BY DATY NULLS FIRST,ID")) {
                        historique.setString(1, id);
                        try (ResultSet mouvement = historique.executeQuery()) {
                            while (mouvement.next()) {
                                String factureLiee = mouvement.getString(1);
                                BigDecimal montantHistorique = mouvement.getBigDecimal(2);
                                java.sql.Date dateHistorique = mouvement.getDate(3);
                                historiqueReste = historiqueReste.subtract(montantHistorique);
                %>
                    <tr>
                        <td><%= dateHistorique == null ? "Date inconnue (ancienne opération)" : dateHistorique.toString() %></td>
                        <td>
                            <% if (factureLiee == null) { %>—
                            <% } else { %>
                                <a href="<%= lien %>?but=vente/vente-arbiochem-fiche.jsp&id=<%= factureLiee %>"><%= factureLiee %></a>
                            <% } %>
                        </td>
                        <td><%= factureLiee == null ? "Remboursement" : "Imputation" %></td>
                        <td><%= montantHistorique %></td>
                        <td><%= dateHistorique == null ? "—" : historiqueReste.max(BigDecimal.ZERO) %></td>
                    </tr>
                <%
                            }
                        }
                    }
                %>
                </tbody>
            </table>
        </div>
    </div>
</div>
</div>


<%
} catch (Exception e) {
    e.printStackTrace();
%>
<script language="JavaScript"> alert('<%=e.getMessage()%>');
		history.back();</script>

<% }%>

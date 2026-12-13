
<%@page import="bean.CGenUtil"%>
<%@page import="paiement.*"%>
<%@page import="user.UserEJB"%>
<%@page import="user.UserEJBBean"%>
<%@page import="utilitaire.UtilDB"%>
<%@page import="java.sql.Connection"%>
<%@page import="java.sql.SQLException"%>
<%@page import="java.sql.Date"%>
<%@page import="java.math.BigDecimal"%>
<%@page import="utilitaire.*"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<%
  try{
    UserEJB u = (UserEJB)session.getAttribute("u");
    String lien = (String)session.getAttribute("lien");
    String acte = request.getParameter("acte");
    String bute = request.getParameter("bute");
    String type = request.getParameter("type");
    String nomtable=request.getParameter("nomtable");
    String id1=request.getParameter("id1");
    String id2=request.getParameter("id2");
    String montant=request.getParameter("montant");
    String tab = "";
    String paiementPar = request.getParameter("paiementPar");
    String[] ids =  request.getParameterValues("ids");
    String redirectUrl = "";

    if (acte.compareToIgnoreCase("paiement_facture") == 0) {
      if(id1!=null && !id1.trim().isEmpty() && id2!=null && !id2.trim().isEmpty()){
        BigDecimal montantDemande = new BigDecimal(montant == null ? "" : montant.trim());
        if (montantDemande.signum() <= 0 || montantDemande.scale() > 2) {
          throw new Exception("Le montant doit être positif et comporter au plus deux décimales.");
        }
        LiaisonPaiement pf = new LiaisonPaiement();
        pf.setId1(id1);
        pf.setId2(id2);
        pf.setMontant(montantDemande.doubleValue());
        if (paiementPar!=null && paiementPar.compareToIgnoreCase("traite") == 0){
          pf.creerPaiementFactureParTraite(u.getUser().getTuppleID(),null);
        } else {
            pf.creerPaiementFacture(u.getUser().getTuppleID(),null);
        }
        tab="paiementFacture-details";
        redirectUrl = lien + "?but=" + ("traite".equalsIgnoreCase(paiementPar)
                ? bute : "vente/vente-arbiochem-fiche.jsp")
                + "&id=" + java.net.URLEncoder.encode(id2, "UTF-8") + "&tab=" + tab;
      }
      else{
      throw new Exception("Completer tous les champs");
      }
    }
    if (acte.compareToIgnoreCase("liaisonFactureCaisse") == 0) {
        String ids_vente=request.getParameter("ids_vente");
        String[] tabVente=ids_vente.split(";");
        LiaisonPaiement lp=new LiaisonPaiement();
        lp.creerPaiementParCaisse1(ids,tabVente,u.getUser().getTuppleID(),null);
        tab="paiementFacture-details";
        if(id2==null || id2.equals("")){
            id2=ids_vente;
        }
        redirectUrl = lien + "?but=" + bute;
    }
%>

<script language="JavaScript">
    document.location.replace("<%=redirectUrl%>");
</script>

<%
}catch (Exception e) {
  e.printStackTrace();
  String messageErreur = e.getMessage() == null ? "Paiement impossible" : e.getMessage();
  messageErreur = messageErreur.replace("\\", "\\\\").replace("'", "\\'")
          .replace("\r", " ").replace("\n", " ");
%>

<script language="JavaScript">
  alert('<%=messageErreur%>');
  history.back();
</script>
<%

  }
%>


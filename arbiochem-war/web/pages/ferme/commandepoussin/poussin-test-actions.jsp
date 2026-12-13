<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="ferme.utils.PoussinTestService" %>
<%
String retour="module.jsp?but=ferme/commandepoussin/commandepoussin-liste.jsp";
try {
    if(session.getValue("u")==null) throw new Exception("Session utilisateur expirée");
    String action=request.getParameter("actionTest"), message;
    if("supprimerChaine".equals(action)) {
        int n=PoussinTestService.supprimerChaineCommande(request.getParameter("idCommande"));
        message="Chaîne supprimée : "+n+" ligne(s). Vous pouvez recommencer le scénario.";
    } else if("viderOccupations".equals(action)) {
        int n=PoussinTestService.viderOccupationsInitiales();
        message="Occupations initiales vidées : "+n+" compartiment(s) remis à zéro.";
    } else throw new Exception("Action de test inconnue");
%><script>alert(<%=org.json.JSONObject.quote(message)%>);window.location='<%=retour%>';</script><%
} catch(Exception e) {
    e.printStackTrace();
%><script>alert(<%=org.json.JSONObject.quote(e.getMessage()==null?"Erreur":e.getMessage())%>);history.back();</script><%
}
%>

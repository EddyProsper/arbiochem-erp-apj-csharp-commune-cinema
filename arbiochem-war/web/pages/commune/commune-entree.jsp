<%@ page import="user.UserEJB,javax.crypto.Mac,javax.crypto.spec.SecretKeySpec,java.nio.charset.StandardCharsets,java.net.URLEncoder" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
// Redirection d'identité seulement : toutes les pages et règles communales sont en C#.
UserEJB erpUser = (UserEJB) session.getAttribute("u");
if (erpUser == null || erpUser.getUser() == null) {
    response.sendRedirect(request.getContextPath() + "/index.jsp");
    return;
}
String secret = System.getenv("CINEMA_SSO_SECRET");
if (secret == null || secret.length() < 32) {
    response.sendError(503, "Le service .NET n'est pas configuré. Lancez utiliser-base-examen.ps1.");
    return;
}
String idUtilisateur = erpUser.getUser().getTuppleID();
long expiration = System.currentTimeMillis() / 1000L + 120L;
Mac mac = Mac.getInstance("HmacSHA256");
mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
byte[] bytes = mac.doFinal((idUtilisateur + "|" + expiration + "|commune").getBytes(StandardCharsets.UTF_8));
StringBuilder signature = new StringBuilder();
for (byte b : bytes) signature.append(String.format("%02x", b & 0xff));
response.sendRedirect("http://localhost:5281/commune/sso?user="
    + URLEncoder.encode(idUtilisateur, "UTF-8") + "&exp=" + expiration + "&sig=" + signature);
%>

<%@ page import="user.UserEJB,javax.crypto.Mac,javax.crypto.spec.SecretKeySpec,java.nio.charset.StandardCharsets,java.net.URLEncoder" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
// Seule liaison d'authentification et d'affichage : aucune règle cinéma Java ici.
UserEJB cinemaUser = (UserEJB) session.getAttribute("u");
if (cinemaUser == null || cinemaUser.getUser() == null) {
    response.sendRedirect(request.getContextPath() + "/index.jsp");
    return;
}
String secret = System.getenv("CINEMA_SSO_SECRET");
if (secret == null || secret.length() < 32) {
    out.print("<div class='alert alert-danger'>Service cinéma .NET non configuré. Lancez utiliser-base-examen.ps1.</div>");
    return;
}
String idUtilisateur = cinemaUser.getUser().getTuppleID();
String vue = "admin".equals(request.getParameter("view")) ? "admin" : "plan";
long expiration = System.currentTimeMillis() / 1000L + 120L;
Mac mac = Mac.getInstance("HmacSHA256");
mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
byte[] bytes = mac.doFinal((idUtilisateur + "|" + expiration).getBytes(StandardCharsets.UTF_8));
StringBuilder signature = new StringBuilder();
for (byte b : bytes) signature.append(String.format("%02x", b & 0xff));
String url = "http://localhost:5281/cinema/sso?user=" + URLEncoder.encode(idUtilisateur, "UTF-8")
        + "&exp=" + expiration + "&sig=" + signature + "&view=" + vue;
%>
<style>
.cinema-dotnet-shell { box-sizing:border-box; margin-left:var(--sidebar-total-width,320px); width:calc(100% - var(--sidebar-total-width,320px)); padding:73px 0 0; background:#f4f6f9; min-height:100vh; }
body.sidebar-collapse .cinema-dotnet-shell,body.submenu-closed .cinema-dotnet-shell { margin-left:var(--sidebar-icons-width,80px); width:calc(100% - var(--sidebar-icons-width,80px)); }
.cinema-dotnet-shell iframe { display:block; width:100%; min-height:calc(100vh - 73px); border:0; background:#f4f6f9; }
@media(max-width:767px) { .cinema-dotnet-shell,body.sidebar-collapse .cinema-dotnet-shell,body.submenu-closed .cinema-dotnet-shell { margin-left:0; width:100%; } }
</style>
<div class="cinema-dotnet-shell"><iframe title="Cinéma .NET" src="<%=url%>" loading="eager"></iframe></div>

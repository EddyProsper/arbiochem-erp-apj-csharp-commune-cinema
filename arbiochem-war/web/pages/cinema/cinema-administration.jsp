<%@ page import="cinema.CinemaService" %>
<%@ page import="cinema.CinemaService.*" %>
<%@ page import="user.UserEJB" %>
<%@ page import="java.math.BigDecimal" %>
<%@ page import="java.sql.Timestamp" %>
<%@ page import="java.time.LocalDateTime" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="java.util.*" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%!
private String cinemaAdminHtml(Object value) {
    if (value == null) return "";
    return String.valueOf(value).replace("&", "&amp;").replace("<", "&lt;")
            .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
}
%>
<%
request.setCharacterEncoding("UTF-8");
UserEJB adminUser = (UserEJB) session.getAttribute("u");
if (adminUser == null || adminUser.getUser() == null) {
    response.sendRedirect(request.getContextPath() + "/index.jsp");
    return;
}
CinemaService adminService = new CinemaService();
String adminMessage = null, adminErreur = null;
boolean cinemaResetAutorise = "admin".equalsIgnoreCase(adminUser.getUser().getLoginuser());
String cinemaResetJeton = (String) session.getAttribute("cinemaResetJeton");
if (cinemaResetJeton == null) {
    cinemaResetJeton = UUID.randomUUID().toString();
    session.setAttribute("cinemaResetJeton", cinemaResetJeton);
}
String adminFilmTarif = request.getParameter("idFilmTarif");
String adminSalleTarif = request.getParameter("idSalleTarif");
String adminDateTarif = request.getParameter("dateEffet");
if (adminDateTarif == null || adminDateTarif.trim().isEmpty())
    adminDateTarif = LocalDate.now().toString();
try {
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String action = request.getParameter("actionCinemaAdmin");
        if ("film".equals(action)) {
            String id = adminService.creerFilm(request.getParameter("titre"),
                    Integer.parseInt(request.getParameter("duree")), request.getParameter("description"),
                    request.getParameter("realisateur"), request.getParameter("genre"),
                    request.getParameter("classification"));
            adminFilmTarif = id;
            adminMessage = "Film créé : " + id;
        } else if ("salle".equals(action)) {
            String id = adminService.creerSalle(request.getParameter("nomSalle"),
                    Integer.parseInt(request.getParameter("nombreRangees")),
                    Integer.parseInt(request.getParameter("placesParRangee")));
            adminSalleTarif = id;
            adminMessage = "Salle créée : " + id;
        } else if ("seance".equals(action)) {
            LocalDateTime dt = LocalDateTime.parse(request.getParameter("dateDebut"));
            String id = adminService.creerSeance(request.getParameter("idFilm"),
                    request.getParameter("idSalle"), Timestamp.valueOf(dt));
            adminMessage = "Séance programmée : " + id;
        } else if ("tarifsSalle".equals(action)) {
            adminFilmTarif = request.getParameter("idFilmTarif");
            adminSalleTarif = request.getParameter("idSalleTarif");
            List<RangeeInfo> rangees = adminService.listerRangeesSalle(adminSalleTarif);
            Map<String,BigDecimal> prix = new LinkedHashMap<String,BigDecimal>();
            for (RangeeInfo r : rangees) {
                String valeur = request.getParameter("prix_" + r.id);
                if (valeur == null || valeur.trim().isEmpty())
                    throw new Exception("Indiquez un prix pour la rangée " + r.code + ".");
                prix.put(r.id, new BigDecimal(valeur.trim()));
            }
            adminService.definirTarifsSalle(adminFilmTarif, adminSalleTarif, prix,
                    Timestamp.valueOf(LocalDate.parse(adminDateTarif).atStartOfDay()));
            adminMessage = "Tarifs des " + rangees.size() + " rangées enregistrés en une opération.";
        } else if ("remisesSalle".equals(action)) {
            adminSalleTarif = request.getParameter("idSalleTarif");
            List<RangeeInfo> rangees = adminService.listerRangeesSalle(adminSalleTarif);
            List<RemiseInfo> regles = new ArrayList<RemiseInfo>();
            for (RangeeInfo r : rangees) {
                String seuil = request.getParameter("seuil_" + r.id);
                if (seuil == null || seuil.trim().isEmpty()) continue;
                RemiseInfo remise = new RemiseInfo();
                remise.categorieReservee = r.id;
                remise.nombrePlace = Integer.parseInt(seuil);
                remise.categorieRemise = request.getParameter("cible_" + r.id);
                remise.nombrePlaceRemise = Integer.parseInt(request.getParameter("nombreRemise_" + r.id));
                remise.valeur = new BigDecimal(request.getParameter("valeurRemise_" + r.id));
                regles.add(remise);
            }
            adminService.definirRemisesSalle(adminSalleTarif, regles);
            adminMessage = regles.size() + " règle(s) de remise enregistrée(s) pour la salle.";
        } else if ("supprimerRemises".equals(action)) {
            if (!cinemaResetAutorise || !cinemaResetJeton.equals(request.getParameter("jetonReset"))
                    || !"SUPPRIMER".equals(request.getParameter("confirmationRemises")))
                throw new Exception("Confirmation de suppression des remises invalide.");
            int nombre = adminService.supprimerToutesRemisesCinema();
            adminMessage = nombre + " règle(s) de remise supprimée(s). Les factures et réservations sont conservées.";
            cinemaResetJeton = UUID.randomUUID().toString();
            session.setAttribute("cinemaResetJeton", cinemaResetJeton);
        } else if ("annulerSeance".equals(action)) {
            adminService.annulerSeance(request.getParameter("idSeance"));
            adminMessage = "Séance annulée. Aucune facture ni réservation active n'a été supprimée.";
        } else if ("retirerSalle".equals(action)) {
            adminService.retirerSalle(request.getParameter("idSalle"));
            adminMessage = "Salle retirée de la programmation.";
        } else if ("reinitialiserCinema".equals(action)) {
            if (!cinemaResetAutorise || !cinemaResetJeton.equals(request.getParameter("jetonReset"))
                    || !"REINITIALISER".equals(request.getParameter("confirmationReset")))
                throw new Exception("Confirmation de réinitialisation invalide.");
            adminMessage = adminService.reinitialiserDonneesTestCinema();
            cinemaResetJeton = UUID.randomUUID().toString();
            session.setAttribute("cinemaResetJeton", cinemaResetJeton);
        }
    }
} catch (Exception e) {
    adminErreur = e.getMessage() == null ? e.toString() : e.getMessage();
}
List<Choix> adminFilms = adminService.listerFilms();
List<Choix> adminSalles = adminService.listerSalles();
List<SeanceInfo> adminSeances = adminService.listerSeances();
if (adminFilmTarif == null && !adminFilms.isEmpty()) adminFilmTarif = adminFilms.get(0).id;
if (adminSalleTarif == null && !adminSalles.isEmpty()) adminSalleTarif = adminSalles.get(0).id;
List<RangeeInfo> adminRangeesTarif = adminService.listerRangeesSalle(adminSalleTarif);
Map<String,BigDecimal> adminTarifs = adminService.tarifsFilmSalle(adminFilmTarif, adminSalleTarif,
        Timestamp.valueOf(LocalDate.parse(adminDateTarif).atStartOfDay()));
Map<String,RemiseInfo> adminRemises = new HashMap<String,RemiseInfo>();
for (RemiseInfo r : adminService.listerRemisesSalle(adminSalleTarif))
    adminRemises.put(r.categorieReservee,r);
String adminModule = request.getContextPath() + "/pages/module.jsp";
%>
<style>
.ca-wrap { box-sizing:border-box; margin-left:var(--sidebar-total-width,320px); width:calc(100% - var(--sidebar-total-width,320px)); padding:94px 22px 36px; background:#f4f6f9; min-height:100vh; min-width:0; }
.ca-wrap * { box-sizing:border-box; }
body.sidebar-collapse .ca-wrap,body.submenu-closed .ca-wrap { margin-left:var(--sidebar-icons-width,80px); width:calc(100% - var(--sidebar-icons-width,80px)); }
.ca-head { display:flex; justify-content:space-between; align-items:center; flex-wrap:wrap; gap:12px; margin-bottom:18px; }
.ca-head h1 { font-size:25px; font-weight:600; margin:0; color:#25344b; }
.ca-grid { display:grid; grid-template-columns:repeat(2,minmax(0,1fr)); gap:16px; }
.ca-card { min-width:0; background:#fff; border:1px solid #e3e8ee; border-radius:8px; padding:20px; box-shadow:0 2px 10px rgba(31,45,61,.04); }
.ca-card h3 { margin:0 0 16px; font-size:18px; font-weight:600; color:#25344b; }
.ca-field { margin-bottom:14px; min-width:0; }
.ca-field label { display:block; font-weight:600; margin-bottom:6px; color:#3a4654; }
.ca-field input,.ca-field select,.ca-field textarea { width:100%; min-width:0; border:1px solid #d2d6de; border-radius:4px; padding:8px; background:#fff; }
.ca-field textarea { min-height:75px; resize:vertical; }
.ca-hint { font-size:12px; color:#697586; margin:0 0 14px; }
.ca-inline { display:grid; grid-template-columns:repeat(2,minmax(0,1fr)); gap:12px; }
.ca-btn { display:inline-block; border:0; border-radius:4px; background:#2864ce; color:white; padding:9px 14px; font-weight:600; cursor:pointer; text-decoration:none; white-space:nowrap; }
.ca-btn.ca-light { background:#fff; color:#2864ce; border:1px solid #cad7ed; }
.ca-btn.ca-danger { background:#fff; color:#b91c1c; border:1px solid #fecaca; }
.ca-btn:disabled { opacity:.5; cursor:not-allowed; }
.ca-presets { display:flex; flex-wrap:wrap; gap:7px; margin:0 0 12px; }
.ca-presets button { background:#edf3fd; color:#2456a6; border:1px solid #cad7ed; border-radius:4px; padding:6px 9px; cursor:pointer; }
.ca-alert { padding:12px; border-radius:4px; margin-bottom:14px; }
.ca-ok { background:#e6f4ea; color:#166534; }.ca-error { background:#fce8e8; color:#991b1b; }
.ca-section { margin-top:16px; }
.ca-tarif-grid { display:grid; grid-template-columns:repeat(auto-fit,minmax(145px,1fr)); gap:10px; margin:10px 0 15px; }
.ca-tarif-grid .ca-field { margin:0; }
.ca-table-scroll { width:100%; overflow-x:auto; }
.ca-table { width:100%; border-collapse:collapse; min-width:710px; }
.ca-table td,.ca-table th { padding:10px; border-bottom:1px solid #e2e8f0; text-align:left; vertical-align:middle; }
.ca-table th { background:#f8fafc; }
.ca-actions { display:flex; flex-wrap:wrap; gap:8px; }
@media(max-width:1050px) { .ca-grid { grid-template-columns:1fr; } }
@media(max-width:767px) { .ca-wrap,body.sidebar-collapse .ca-wrap,body.submenu-closed .ca-wrap { margin-left:0; width:100%; padding:86px 14px 28px; } .ca-inline { grid-template-columns:1fr; gap:0; } }
</style>
<div class="ca-wrap">
    <div class="ca-head">
        <h1>Administration du cinéma</h1>
        <a class="ca-btn ca-light" href="<%=adminModule%>?but=cinema/cinema-plan.jsp">Séances et billetterie</a>
    </div>
    <% if (adminMessage != null) { %><div class="ca-alert ca-ok"><%=cinemaAdminHtml(adminMessage)%></div><% } %>
    <% if (adminErreur != null) { %><div class="ca-alert ca-error"><%=cinemaAdminHtml(adminErreur)%></div><% } %>

    <div class="ca-grid">
        <form class="ca-card" method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp">
            <h3>Créer un film</h3>
            <input type="hidden" name="actionCinemaAdmin" value="film">
            <div class="ca-field"><label for="ca-titre">Titre</label><input id="ca-titre" name="titre" required></div>
            <div class="ca-field"><label for="ca-duree">Durée (minutes)</label><input id="ca-duree" type="number" name="duree" min="1" required></div>
            <div class="ca-field"><label for="ca-realisateur">Réalisateur</label><input id="ca-realisateur" name="realisateur"></div>
            <div class="ca-inline">
                <div class="ca-field"><label for="ca-genre">Genre</label><input id="ca-genre" name="genre"></div>
                <div class="ca-field"><label for="ca-classification">Classification</label><input id="ca-classification" name="classification" placeholder="Tous publics, -12…"></div>
            </div>
            <div class="ca-field"><label for="ca-description">Description</label><textarea id="ca-description" name="description"></textarea></div>
            <button class="ca-btn" type="submit">Créer le film</button>
        </form>

        <form class="ca-card" method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp">
            <h3>Créer une salle</h3>
            <input type="hidden" name="actionCinemaAdmin" value="salle">
            <div class="ca-field"><label for="ca-nom-salle">Nom</label><input id="ca-nom-salle" name="nomSalle" required></div>
            <p class="ca-hint">Choisissez un format ; les rangées A, B, C… et leurs places seront créées automatiquement.</p>
            <div class="ca-presets">
                <button type="button" data-rangees="3" data-places="5">Démo · 15 places</button>
                <button type="button" data-rangees="8" data-places="10">Petite · 80 places</button>
                <button type="button" data-rangees="10" data-places="12">Standard · 120 places</button>
                <button type="button" data-rangees="12" data-places="14">Grande · 168 places</button>
            </div>
            <div class="ca-inline">
                <div class="ca-field"><label for="ca-nb-rangees">Nombre de rangées</label><input id="ca-nb-rangees" type="number" name="nombreRangees" min="1" max="26" value="10" required></div>
                <div class="ca-field"><label for="ca-nb-places">Places par rangée</label><input id="ca-nb-places" type="number" name="placesParRangee" min="1" max="30" value="12" required></div>
            </div>
            <p class="ca-hint" id="ca-capacite">Capacité : 120 places.</p>
            <button class="ca-btn" type="submit">Créer la salle et ses places</button>
        </form>

        <form class="ca-card" method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp">
            <h3>Programmer une séance</h3>
            <input type="hidden" name="actionCinemaAdmin" value="seance">
            <div class="ca-field"><label>Film</label><select name="idFilm" required>
                <% for (Choix x : adminFilms) { %><option value="<%=cinemaAdminHtml(x.id)%>"><%=cinemaAdminHtml(x.libelle)%></option><% } %>
            </select></div>
            <div class="ca-field"><label>Salle</label><select name="idSalle" required>
                <% for (Choix x : adminSalles) { %><option value="<%=cinemaAdminHtml(x.id)%>"><%=cinemaAdminHtml(x.libelle)%></option><% } %>
            </select></div>
            <div class="ca-field"><label>Date et heure de début</label><input type="datetime-local" name="dateDebut" required></div>
            <button class="ca-btn" type="submit" <%=adminFilms.isEmpty() || adminSalles.isEmpty() ? "disabled" : ""%>>Programmer sans chevauchement</button>
        </form>

        <div class="ca-card" id="ca-tarifs">
            <h3>Tarifs d’un film par rangée</h3>
            <p class="ca-hint">Choisissez une date : le nouveau tarif s'applique aux séances à partir de ce jour, jusqu'au prochain changement. Les séances antérieures gardent leur tarif.</p>
            <form method="get" action="<%=adminModule%>#ca-tarifs">
                <input type="hidden" name="but" value="cinema/cinema-administration.jsp">
                <div class="ca-inline">
                    <div class="ca-field"><label>Film</label><select name="idFilmTarif" onchange="this.form.submit()">
                        <% for (Choix x : adminFilms) { %><option value="<%=cinemaAdminHtml(x.id)%>" <%=x.id.equals(adminFilmTarif) ? "selected" : ""%>><%=cinemaAdminHtml(x.libelle)%></option><% } %>
                    </select></div>
                    <div class="ca-field"><label>Salle</label><select name="idSalleTarif" onchange="this.form.submit()">
                        <% for (Choix x : adminSalles) { %><option value="<%=cinemaAdminHtml(x.id)%>" <%=x.id.equals(adminSalleTarif) ? "selected" : ""%>><%=cinemaAdminHtml(x.libelle)%></option><% } %>
                    </select></div>
                </div>
                <div class="ca-field"><label>Date d'application</label><input type="date" name="dateEffet" value="<%=cinemaAdminHtml(adminDateTarif)%>" onchange="this.form.submit()" required></div>
            </form>
            <% if (!adminRangeesTarif.isEmpty()) { %>
            <form method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp#ca-tarifs">
                <input type="hidden" name="actionCinemaAdmin" value="tarifsSalle">
                <input type="hidden" name="idFilmTarif" value="<%=cinemaAdminHtml(adminFilmTarif)%>">
                <input type="hidden" name="idSalleTarif" value="<%=cinemaAdminHtml(adminSalleTarif)%>">
                <input type="hidden" name="dateEffet" value="<%=cinemaAdminHtml(adminDateTarif)%>">
                <div class="ca-tarif-grid">
                    <% for (RangeeInfo r : adminRangeesTarif) { %>
                    <div class="ca-field"><label for="prix_<%=cinemaAdminHtml(r.id)%>">Rangée <%=cinemaAdminHtml(r.code)%> · Ar</label>
                        <input id="prix_<%=cinemaAdminHtml(r.id)%>" type="number" name="prix_<%=cinemaAdminHtml(r.id)%>" min="0" step="0.01"
                               value="<%=adminTarifs.containsKey(r.id) ? cinemaAdminHtml(adminTarifs.get(r.id)) : ""%>" required>
                    </div>
                    <% } %>
                </div>
                <button class="ca-btn" type="submit">Enregistrer tous les tarifs</button>
            </form>
            <h3 style="margin-top:26px">Remises par rangée pour cette salle</h3>
            <p class="ca-hint">Exemple : 4 places A donnent 50 % sur 1 place B dans la même réservation ou le même achat. Une rangée sans seuil n'a pas de règle. La remise n'est jamais appliquée deux fois à une place.</p>
            <form method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp#ca-tarifs">
                <input type="hidden" name="actionCinemaAdmin" value="remisesSalle">
                <input type="hidden" name="idSalleTarif" value="<%=cinemaAdminHtml(adminSalleTarif)%>">
                <div class="ca-table-scroll"><table class="ca-table">
                    <thead><tr><th>Rangée réservée</th><th>Places nécessaires</th><th>Rangée remisée</th><th>Places remisées</th><th>Remise %</th></tr></thead>
                    <tbody><% for (int ri=0;ri<adminRangeesTarif.size();ri++) {
                        RangeeInfo source=adminRangeesTarif.get(ri);
                        RemiseInfo regle=adminRemises.get(source.id);
                        String cibleDefaut=regle!=null ? regle.categorieRemise :
                                adminRangeesTarif.get((ri+1)%adminRangeesTarif.size()).id;
                    %><tr>
                        <td>Rangée <%=cinemaAdminHtml(source.code)%></td>
                        <td><input type="number" min="1" name="seuil_<%=cinemaAdminHtml(source.id)%>" value="<%=regle!=null?regle.nombrePlace:""%>" placeholder="aucune règle"></td>
                        <td><select name="cible_<%=cinemaAdminHtml(source.id)%>">
                            <% for(RangeeInfo cible:adminRangeesTarif) { if(!cible.id.equals(source.id)) { %>
                            <option value="<%=cinemaAdminHtml(cible.id)%>" <%=cible.id.equals(cibleDefaut)?"selected":""%>>Rangée <%=cinemaAdminHtml(cible.code)%></option>
                            <% }} %>
                        </select></td>
                        <td><input type="number" min="1" name="nombreRemise_<%=cinemaAdminHtml(source.id)%>" value="<%=regle!=null?regle.nombrePlaceRemise:1%>"></td>
                        <td><input type="number" min="0.01" max="100" step="0.01" name="valeurRemise_<%=cinemaAdminHtml(source.id)%>" value="<%=regle!=null?cinemaAdminHtml(regle.valeur):50%>"></td>
                    </tr><% } %></tbody>
                </table></div>
                <button class="ca-btn" type="submit">Enregistrer les remises de la salle</button>
            </form>
            <% if (cinemaResetAutorise) { %>
            <form method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp#ca-tarifs"
                  onsubmit="return confirm('Supprimer toutes les règles de remise de toutes les salles ?');" style="margin-top:14px">
                <input type="hidden" name="actionCinemaAdmin" value="supprimerRemises">
                <input type="hidden" name="jetonReset" value="<%=cinemaAdminHtml(cinemaResetJeton)%>">
                <label for="ca-confirmation-remises">Saisir SUPPRIMER pour effacer toutes les remises</label>
                <input id="ca-confirmation-remises" name="confirmationRemises" required pattern="SUPPRIMER" autocomplete="off">
                <button class="ca-btn ca-danger" type="submit">Supprimer toutes les remises</button>
            </form>
            <% } %>
            <% } else { %><p class="ca-hint">Créez une salle pour définir ses tarifs.</p><% } %>
        </div>
    </div>

    <div class="ca-card ca-section">
        <h3>Séances programmées</h3>
        <p class="ca-hint">L’annulation est refusée si des billets sont vendus ou si des réservations sont encore actives.</p>
        <div class="ca-table-scroll"><table class="ca-table">
            <thead><tr><th>Séance</th><th>Film</th><th>Réalisateur / genre</th><th>Salle</th><th>Début</th><th>Fin</th><th>Billets vendus</th><th>État</th><th>Action</th></tr></thead>
            <tbody><% for (SeanceInfo s : adminSeances) { %><tr>
                <td><%=cinemaAdminHtml(s.id)%></td><td><%=cinemaAdminHtml(s.film)%></td>
                <td><%=cinemaAdminHtml(s.realisateur)%><br><small><%=cinemaAdminHtml(s.genre)%> · <%=cinemaAdminHtml(s.classification)%> · <%=s.dureeMinutes%> min</small></td>
                <td><%=cinemaAdminHtml(s.salle)%></td>
                <td><%=cinemaAdminHtml(s.debut)%></td><td><%=cinemaAdminHtml(s.fin)%></td><td><%=s.billetsVendus%></td><td><%=cinemaAdminHtml(s.statut)%></td>
                <td><% if ("PROGRAMMEE".equals(s.statut)) { %>
                    <form method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp" onsubmit="return confirm('Annuler cette séance ? Les réservations actives ou les billets vendus bloqueront cette action.');">
                        <input type="hidden" name="actionCinemaAdmin" value="annulerSeance">
                        <input type="hidden" name="idSeance" value="<%=cinemaAdminHtml(s.id)%>">
                        <button class="ca-btn ca-danger" type="submit">Annuler la séance</button>
                    </form>
                <% } %></td>
            </tr><% } %></tbody>
        </table></div>
    </div>

    <div class="ca-card ca-section">
        <h3>Salles</h3>
        <p class="ca-hint">Une salle avec un historique de réservation ou de vente est conservée. Annulez d’abord ses séances programmées.</p>
        <div class="ca-table-scroll"><table class="ca-table">
            <thead><tr><th>Salle</th><th>Action</th></tr></thead>
            <tbody><% for (Choix s : adminSalles) { %><tr>
                <td><%=cinemaAdminHtml(s.libelle)%></td>
                <td><form method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp" onsubmit="return confirm('Retirer cette salle de la programmation ?');">
                    <input type="hidden" name="actionCinemaAdmin" value="retirerSalle">
                    <input type="hidden" name="idSalle" value="<%=cinemaAdminHtml(s.id)%>">
                    <button class="ca-btn ca-danger" type="submit">Supprimer la salle</button>
                </form></td>
            </tr><% } %></tbody>
        </table></div>
    </div>
    <% if (cinemaResetAutorise) { %>
    <div class="ca-card ca-section">
        <h3>Réinitialiser les tests cinéma</h3>
        <p class="ca-hint">Supprime définitivement les réservations, billets, achats, factures cinéma, encaissements et écritures liées. Les films, salles, tarifs et séances restent inchangés. Disponible uniquement sur ARBIOCHEMSTANDARD.</p>
        <form method="post" action="<%=adminModule%>?but=cinema/cinema-administration.jsp" onsubmit="return confirm('Supprimer définitivement toutes les réservations, factures et paiements cinéma de test ?');">
            <input type="hidden" name="actionCinemaAdmin" value="reinitialiserCinema">
            <input type="hidden" name="jetonReset" value="<%=cinemaAdminHtml(cinemaResetJeton)%>">
            <div class="ca-field"><label for="ca-confirmation-reset">Saisir REINITIALISER pour confirmer</label>
                <input id="ca-confirmation-reset" name="confirmationReset" required autocomplete="off" pattern="REINITIALISER"></div>
            <button class="ca-btn ca-danger" type="submit">Réinitialiser réservations et factures cinéma</button>
        </form>
    </div>
    <% } %>
</div>
<script>
(function () {
    var rangees = document.getElementById('ca-nb-rangees');
    var places = document.getElementById('ca-nb-places');
    var capacite = document.getElementById('ca-capacite');
    function actualiser() {
        capacite.textContent = 'Capacité : ' + ((Number(rangees.value) || 0) * (Number(places.value) || 0)) + ' places.';
    }
    rangees.addEventListener('input', actualiser);
    places.addEventListener('input', actualiser);
    document.querySelectorAll('.ca-presets button').forEach(function (bouton) {
        bouton.addEventListener('click', function () {
            rangees.value = bouton.getAttribute('data-rangees');
            places.value = bouton.getAttribute('data-places');
            actualiser();
        });
    });
})();
</script>

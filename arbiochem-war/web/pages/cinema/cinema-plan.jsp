<%@ page import="cinema.CinemaService" %>
<%@ page import="cinema.CinemaService.*" %>
<%@ page import="user.UserEJB" %>
<%@ page import="java.math.BigDecimal" %>
<%@ page import="java.text.DecimalFormat" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ page import="java.util.*" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%!
private String cinemaHtml(Object value) {
    if (value == null) return "";
    return String.valueOf(value).replace("&", "&amp;").replace("<", "&lt;")
            .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
}
%>
<%
request.setCharacterEncoding("UTF-8");
UserEJB cinemaUser = (UserEJB) session.getValue("u");
if (cinemaUser == null || cinemaUser.getUser() == null) {
    response.sendRedirect(request.getContextPath() + "/index.jsp");
    return;
}
String cinemaRefUser = cinemaUser.getUser().getTuppleID();
CinemaService cinemaService = new CinemaService();
String cinemaMessage = null;
String cinemaErreur = null;
String cinemaAction = request.getParameter("actionCinema");
String cinemaSeanceId = request.getParameter("idSeance");
try {
    if ("reserver".equals(cinemaAction)) {
        ResultatOperation r = cinemaService.reserver(cinemaSeanceId,
                request.getParameter("idClient"), request.getParameterValues("places"),
                cinemaRefUser, request.getParameter("tokenOperation"));
        cinemaMessage = r.message;
    } else if ("acheter".equals(cinemaAction)) {
        ResultatOperation r = cinemaService.acheter(cinemaSeanceId,
                request.getParameter("idClient"), request.getParameterValues("places"),
                request.getParameter("idCaisse"), request.getParameter("idModePaiement"),
                cinemaRefUser, request.getParameter("tokenOperation"));
        cinemaMessage = r.message;
    } else if ("acheterReservation".equals(cinemaAction)) {
        ResultatOperation r = cinemaService.acheterReservation(
                request.getParameter("idReservation"), request.getParameter("idCaisse"),
                request.getParameter("idModePaiement"), cinemaRefUser,
                request.getParameter("tokenOperation"));
        cinemaMessage = r.message;
    } else if ("annulerReservation".equals(cinemaAction)) {
        cinemaService.annulerReservation(request.getParameter("idReservation"), cinemaRefUser);
        cinemaMessage = "Réservation annulée : les places non vendues sont de nouveau disponibles.";
    } else if ("payer".equals(cinemaAction)) {
        ResultatOperation r = cinemaService.payerAchat(request.getParameter("idAchat"),
                request.getParameter("idCaisse"), request.getParameter("idModePaiement"),
                new BigDecimal(request.getParameter("montantPaiement")), cinemaRefUser,
                request.getParameter("tokenOperation"));
        cinemaMessage = r.message;
    }
} catch (Exception e) {
    cinemaErreur = e.getMessage() == null ? e.toString() : e.getMessage();
}

List<SeanceInfo> cinemaSeances = new ArrayList<SeanceInfo>();
for (SeanceInfo s : cinemaService.listerSeances()) {
    if ("PROGRAMMEE".equals(s.statut)) cinemaSeances.add(s);
}
if ((cinemaSeanceId == null || cinemaSeanceId.trim().isEmpty()) && !cinemaSeances.isEmpty()) {
    cinemaSeanceId = cinemaSeances.get(0).id;
}
SeanceInfo cinemaSeanceSelectionnee = null;
for (SeanceInfo s : cinemaSeances) {
    if (s.id.equals(cinemaSeanceId)) { cinemaSeanceSelectionnee = s; break; }
}
List<PlaceInfo> cinemaPlaces = cinemaService.chargerPlan(cinemaSeanceId);
List<RemiseInfo> cinemaRemises = cinemaService.listerRemisesSalle(
        cinemaSeanceSelectionnee == null ? null : cinemaSeanceSelectionnee.idSalle);
Map<String,BigDecimal> cinemaPrixRangees = new HashMap<String,BigDecimal>();
for (PlaceInfo p : cinemaPlaces) cinemaPrixRangees.put(p.rangee, p.prixActuel);
BigDecimal cinemaPrixStandard = cinemaPrixRangees.containsKey("A") ? cinemaPrixRangees.get("A") : cinemaPrixRangees.get("B");
List<Choix> cinemaClients = cinemaService.listerClients();
List<Choix> cinemaCaisses = cinemaService.listerCaisses();
List<Choix> cinemaModes = cinemaService.listerModesPaiement();
List<ReservationInfo> cinemaReservations = cinemaService.listerReservations();
List<AchatInfo> cinemaAchats = cinemaService.listerAchats();
DecimalFormat cinemaNombre = new DecimalFormat("#,##0.##");
SimpleDateFormat cinemaDate = new SimpleDateFormat("dd/MM/yyyy HH:mm");
SimpleDateFormat cinemaJour = new SimpleDateFormat("EEEE", Locale.FRENCH);
String cinemaModule = request.getContextPath() + "/pages/module.jsp";
%>

<style>
.cinema-wrap { box-sizing:border-box; margin-left:var(--sidebar-total-width,320px); width:calc(100% - var(--sidebar-total-width,320px)); min-width:0; padding:94px 22px 36px; background:#f4f6f9; min-height:100vh; }
.cinema-wrap * { box-sizing:border-box; }
body.sidebar-collapse .cinema-wrap,body.submenu-closed .cinema-wrap { margin-left:var(--sidebar-icons-width,80px); width:calc(100% - var(--sidebar-icons-width,80px)); }
.cinema-header { display:flex; justify-content:space-between; align-items:center; gap:16px; margin-bottom:18px; }
.cinema-header h1 { margin:0 0 6px; color:#25344b; font-size:25px; font-weight:600; }
.cinema-card { min-width:0; background:#fff; border:1px solid #e3e8ee; border-radius:8px; padding:20px; margin-bottom:18px; box-shadow:0 2px 10px rgba(31,45,61,.04); }
.cinema-grid { display:grid; grid-template-columns:repeat(auto-fit,minmax(220px,1fr)); gap:14px; }
.cinema-field label { display:block; margin-bottom:6px; font-weight:600; color:#334155; }
.cinema-field select,.cinema-field input { width:100%; height:40px; border:1px solid #d2d6de; border-radius:4px; padding:0 10px; }
.cinema-auditorium { width:100%; overflow-x:auto; padding:10px 0 4px; }
.cinema-seating { min-width:max-content; width:fit-content; margin:0 auto; padding:0 18px; }
.cinema-screen { width:72%; margin:12px auto 28px; padding:9px; color:white; text-align:center; letter-spacing:5px; background:linear-gradient(90deg,#64748b,#1e293b,#64748b); border-radius:50% 50% 8px 8px; box-shadow:0 10px 18px rgba(15,23,42,.2); }
.cinema-row { display:flex; align-items:center; justify-content:center; gap:9px; margin:10px 0; width:max-content; min-width:100%; }
.cinema-row-name { width:84px; text-align:right; padding-right:10px; font-weight:700; color:#475569; }
.cinema-seat-input { position:absolute; opacity:0; pointer-events:none; }
.cinema-seat { display:block; width:62px; min-height:58px; border:2px solid #b8c0c8; background:#f2f1ed; color:#454b54; border-radius:9px 9px 14px 14px; cursor:pointer; text-align:center; padding:5px 2px; transition:.15s; }
.cinema-seat.categorie-standard { border-color:#b9b9b5; background:#f2f1ed; color:#454b54; }
.cinema-seat.categorie-confort { border-color:#8bc9bb; background:#def6ef; color:#196e60; }
.cinema-seat.categorie-vip { border-color:#d9aa75; background:#fff0dc; color:#94561b; }
.cinema-seat small { display:block; font-size:10px; line-height:13px; }
.cinema-seat:hover { transform:translateY(-2px); }
.cinema-seat.reservee { border-color:#9a7bd0; background:#ede5fa; color:#5c3b87; }
.cinema-seat.vendue { border-color:#ef4444; background:#fee2e2; color:#7f1d1d; cursor:not-allowed; }
.cinema-seat-input:checked + .cinema-seat { background:#2563eb; border-color:#1d4ed8; color:white; transform:translateY(-3px); box-shadow:0 5px 12px rgba(37,99,235,.35); }
.cinema-legend { display:flex; justify-content:center; flex-wrap:wrap; gap:16px; margin:20px 0; }
.cinema-dot { display:inline-block; width:14px; height:14px; border-radius:4px; margin-right:5px; vertical-align:-2px; }
.cinema-legend-title { text-align:center; color:#526173; font-size:12px; font-weight:600; margin-top:18px; }
.cinema-total { font-size:20px; font-weight:700; color:#0f172a; text-align:right; padding:12px 0; }
.cinema-actions { display:flex; justify-content:flex-end; gap:10px; flex-wrap:wrap; }
.cinema-btn { display:inline-block; border:0; border-radius:4px; padding:10px 16px; color:#fff; background:#2864ce; cursor:pointer; font-weight:600; }
.cinema-btn.orange { background:#d97706; }.cinema-btn.red { background:#dc2626; }.cinema-btn.green { background:#15803d; }
.cinema-btn.light { color:#1e293b; background:#e2e8f0; text-decoration:none; }
.cinema-alert { border-radius:8px; padding:12px 15px; margin-bottom:15px; }
.cinema-alert.ok { background:#dcfce7; color:#166534; }.cinema-alert.error { background:#fee2e2; color:#991b1b; }
.cinema-table { width:100%; min-width:900px; border-collapse:collapse; font-size:13px; }
.cinema-table th,.cinema-table td { border-bottom:1px solid #e2e8f0; padding:9px 7px; text-align:left; vertical-align:middle; }
.cinema-table th { background:#f8fafc; color:#475569; }
.cinema-pay { display:flex; gap:6px; align-items:center; flex-wrap:wrap; }
.cinema-pay select,.cinema-pay input { height:31px; width:115px; min-width:0; border:1px solid #cbd5e1; border-radius:5px; }
.cinema-res-actions { display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
.cinema-res-actions .cinema-btn { white-space:nowrap; }
.cinema-help { color:#526173; font-size:13px; margin:0 0 12px; }
.cinema-film-info { display:flex; justify-content:space-between; flex-wrap:wrap; gap:14px; margin-top:18px; padding-top:16px; border-top:1px solid #e2e8f0; }
.cinema-film-info h3 { margin:0 0 8px; color:#25344b; }
.cinema-film-info p { margin:4px 0; color:#526173; }
.cinema-sold-count { align-self:center; padding:10px 14px; border-radius:5px; background:#edf3fd; color:#2456a6; font-weight:700; }
.cinema-promo { display:inline-block; margin:7px 7px 0 0; padding:5px 9px; border-radius:4px; background:#fef3c7; color:#92400e; font-weight:700; }
@media(max-width:767px){.cinema-wrap,body.sidebar-collapse .cinema-wrap,body.submenu-closed .cinema-wrap{margin-left:0;width:100%;padding:86px 14px 28px}.cinema-header{align-items:flex-start;flex-direction:column}.cinema-row-name{min-width:70px}.cinema-seat{min-width:55px}}
</style>

<div class="cinema-wrap">
    <div class="cinema-header">
        <div>
            <h1><i class="fa fa-film"></i> Cinéma Arbiochem</h1>
            <div>Plan de salle, réservation, achat, facture et paiement caisse</div>
        </div>
        <a class="cinema-btn light" href="<%=cinemaModule%>?but=cinema/cinema-administration.jsp">Administration cinéma</a>
    </div>

    <% if (cinemaMessage != null) { %>
        <div class="cinema-alert ok"><%=cinemaHtml(cinemaMessage)%></div>
    <% } %>
    <% if (cinemaErreur != null) { %>
        <div class="cinema-alert error"><%=cinemaHtml(cinemaErreur)%></div>
    <% } %>

    <div class="cinema-card">
        <form method="get" action="<%=cinemaModule%>">
            <input type="hidden" name="but" value="cinema/cinema-plan.jsp">
            <div class="cinema-field">
                <label>Séance</label>
                <select name="idSeance" onchange="this.form.submit()">
                    <% for (SeanceInfo s : cinemaSeances) { %>
                    <option value="<%=cinemaHtml(s.id)%>" <%=s.id.equals(cinemaSeanceId)?"selected":""%>>
                        <%=cinemaHtml(s.film)%> — <%=cinemaHtml(s.salle)%> — <%=cinemaJour.format(s.debut)%> <%=cinemaDate.format(s.debut)%> — <%=cinemaHtml(s.statut)%>
                    </option>
                    <% } %>
                </select>
            </div>
        </form>
        <% if (cinemaSeanceSelectionnee != null) { %>
        <div class="cinema-film-info">
            <div>
                <h3><%=cinemaHtml(cinemaSeanceSelectionnee.film)%></h3>
                <p><%=cinemaJour.format(cinemaSeanceSelectionnee.debut)%> <%=cinemaDate.format(cinemaSeanceSelectionnee.debut)%> · <%=cinemaHtml(cinemaSeanceSelectionnee.salle)%></p>
                <p>Réalisateur : <%=cinemaHtml(cinemaSeanceSelectionnee.realisateur)%> · Genre : <%=cinemaHtml(cinemaSeanceSelectionnee.genre)%> · Durée : <%=cinemaSeanceSelectionnee.dureeMinutes%> min · Classification : <%=cinemaHtml(cinemaSeanceSelectionnee.classification)%></p>
                <% for (RemiseInfo remise : cinemaRemises) { %>
                <span class="cinema-promo"><%=remise.nombrePlace%> place(s) <%=cinemaHtml(remise.codeReserve)%> → −<%=cinemaHtml(remise.valeur)%> % sur <%=remise.nombrePlaceRemise%> place(s) <%=cinemaHtml(remise.codeRemise)%></span>
                <% } %>
                <% if (cinemaSeanceSelectionnee.description != null && !cinemaSeanceSelectionnee.description.trim().isEmpty()) { %>
                <p><%=cinemaHtml(cinemaSeanceSelectionnee.description)%></p>
                <% } %>
            </div>
            <div class="cinema-sold-count">Billets vendus : <%=cinemaSeanceSelectionnee.billetsVendus%> / <%=cinemaPlaces.size()%><br>Total des billets vendus : <%=cinemaNombre.format(cinemaSeanceSelectionnee.totalBilletsVendus)%> Ar</div>
        </div>
        <% } %>
    </div>

    <form method="post" action="<%=cinemaModule%>?but=cinema/cinema-plan.jsp&idSeance=<%=cinemaHtml(cinemaSeanceId)%>" class="cinema-card" id="cinemaSelectionForm">
        <input type="hidden" name="idSeance" value="<%=cinemaHtml(cinemaSeanceId)%>">
        <input type="hidden" name="tokenOperation" value="<%=UUID.randomUUID().toString()%>">
        <div class="cinema-grid">
            <div class="cinema-field">
                <label>Client</label>
                <select name="idClient" required>
                    <option value="">-- choisir le client --</option>
                    <% for (Choix c : cinemaClients) { %>
                    <option value="<%=cinemaHtml(c.id)%>"><%=cinemaHtml(c.libelle)%> — <%=cinemaHtml(c.id)%></option>
                    <% } %>
                </select>
            </div>
            <div class="cinema-field">
                <label>Caisse (pour l'achat)</label>
                <select name="idCaisse"><option value="">-- choisir la caisse --</option>
                    <% for (Choix c : cinemaCaisses) { %><option value="<%=cinemaHtml(c.id)%>"><%=cinemaHtml(c.libelle)%></option><% } %>
                </select>
            </div>
            <div class="cinema-field">
                <label>Mode de paiement (pour l'achat)</label>
                <select name="idModePaiement"><option value="">-- choisir le mode --</option>
                    <% for (Choix m : cinemaModes) { %><option value="<%=cinemaHtml(m.id)%>"><%=cinemaHtml(m.libelle)%></option><% } %>
                </select>
            </div>
        </div>

        <p class="cinema-help">Les couleurs des places disponibles indiquent leur catégorie. Une place réservée n'est plus sélectionnable : validez-la depuis la liste des réservations. Pour un achat direct, choisissez la caisse et le mode de paiement.</p>
        <div class="cinema-auditorium"><div class="cinema-seating">
        <div class="cinema-screen">ÉCRAN</div>
        <%
        String cinemaRangee = null;
        for (PlaceInfo p : cinemaPlaces) {
            if (!p.rangee.equals(cinemaRangee)) {
                if (cinemaRangee != null) out.print("</div>");
                cinemaRangee = p.rangee;
        %>
            <div class="cinema-row"><div class="cinema-row-name">Rangée <%=cinemaHtml(cinemaRangee)%></div>
        <%  }
            boolean disponible = CinemaService.DISPONIBLE.equals(p.statut);
            String cssStatut = CinemaService.RESERVEE.equals(p.statut) ? "reservee" : CinemaService.VENDUE.equals(p.statut) ? "vendue" : "";
            String categorie = "A".equals(p.rangee) || "B".equals(p.rangee) ? "standard" :
                    "C".equals(p.rangee) ? "confort" : "D".equals(p.rangee) ? "vip" : "";
        %>
            <div>
                <input class="cinema-seat-input" type="checkbox" name="places" id="seat_<%=cinemaHtml(p.id)%>"
                       value="<%=cinemaHtml(p.id)%>" data-prix="<%=p.prix%>" data-rangee="<%=cinemaHtml(p.rangee)%>" <%=disponible?"":"disabled"%>>
                <label class="cinema-seat categorie-<%=categorie%> <%=cssStatut%>" for="seat_<%=cinemaHtml(p.id)%>" title="<%=cinemaHtml(categorie)%> · <%=cinemaHtml(p.statut)%>">
                    <strong><%=cinemaHtml(p.code)%></strong>
                    <small class="cinema-seat-price"><%=cinemaNombre.format(p.prix)%> Ar</small>
                    <% if (!CinemaService.DISPONIBLE.equals(p.statut)) { %><small><%=cinemaHtml(p.statut)%></small><% } %>
                </label>
            </div>
        <% }
        if (cinemaRangee != null) out.print("</div>");
        %>
        </div></div>

        <div class="cinema-legend-title">Catégories des places disponibles</div>
        <div class="cinema-legend">
            <% if (cinemaPrixStandard != null) { %><span><i class="cinema-dot" style="background:#f2f1ed;border:1px solid #b9b9b5"></i>Standard · <%=cinemaNombre.format(cinemaPrixStandard)%> Ar (A–B)</span><% } %>
            <% if (cinemaPrixRangees.containsKey("C")) { %><span><i class="cinema-dot" style="background:#def6ef;border:1px solid #8bc9bb"></i>Confort · <%=cinemaNombre.format(cinemaPrixRangees.get("C"))%> Ar (C)</span><% } %>
            <% if (cinemaPrixRangees.containsKey("D")) { %><span><i class="cinema-dot" style="background:#fff0dc;border:1px solid #d9aa75"></i>VIP · <%=cinemaNombre.format(cinemaPrixRangees.get("D"))%> Ar (D)</span><% } %>
        </div>
        <div class="cinema-legend-title">État des places</div>
        <div class="cinema-legend">
            <span><i class="cinema-dot" style="background:#ede5fa;border:1px solid #9a7bd0"></i>Réservée</span>
            <span><i class="cinema-dot" style="background:#fee2e2;border:1px solid #ef4444"></i>Vendue</span>
            <span><i class="cinema-dot" style="background:#2563eb"></i>Sélectionnée</span>
        </div>
        <div class="cinema-total"><span id="cinemaSelectionCount">0</span> place(s) — Remise : <span id="cinemaSelectionReduction">0</span> Ar — Total : <span id="cinemaSelectionTotal">0</span> Ar</div>
        <div class="cinema-actions">
            <button class="cinema-btn orange" type="submit" name="actionCinema" value="reserver">Confirmer la réservation</button>
            <button class="cinema-btn green" type="submit" name="actionCinema" value="acheter">Acheter, facturer et encaisser</button>
        </div>
    </form>

    <div class="cinema-card">
        <h3>Réservations</h3>
        <p class="cinema-help">Une réservation bloque les places sans créer de facture. Choisissez une caisse et un mode, puis validez pour créer la facture et l'encaissement ensemble. Le prix réservé reste celui enregistré lors de la réservation.</p>
        <div style="overflow:auto">
            <table class="cinema-table">
                <thead><tr><th>Réservation</th><th>Séance</th><th>Client</th><th>Places</th><th>Prix réservé</th><th>Tarif actuel</th><th>État</th><th>Action</th></tr></thead>
                <tbody>
                <% for (ReservationInfo r : cinemaReservations) { %>
                    <tr>
                        <td><%=cinemaHtml(r.id)%><br><small><%=cinemaDate.format(r.dateReservation)%></small></td>
                        <td><%=cinemaHtml(r.film)%><br><small><%=cinemaDate.format(r.debut)%></small></td>
                        <td><%=cinemaHtml(r.client)%></td><td><%=cinemaHtml(r.places)%></td>
                        <td><%=cinemaNombre.format(r.montantReserve)%> Ar</td>
                        <td><%=cinemaNombre.format(r.montantActuel)%> Ar</td>
                        <td><%=cinemaHtml(r.statut)%></td>
                        <td>
                        <% if ("ACTIVE".equals(r.statut)) { %>
                            <div class="cinema-res-actions">
                            <form class="cinema-pay" method="post" action="<%=cinemaModule%>?but=cinema/cinema-plan.jsp&idSeance=<%=cinemaHtml(r.idSeance)%>#cinema-achats">
                                <input type="hidden" name="actionCinema" value="acheterReservation">
                                <input type="hidden" name="idReservation" value="<%=cinemaHtml(r.id)%>">
                                <input type="hidden" name="tokenOperation" value="<%=UUID.randomUUID().toString()%>">
                                <select name="idCaisse" aria-label="Caisse" required><option value="">Caisse</option>
                                    <% for (Choix c : cinemaCaisses) { %><option value="<%=cinemaHtml(c.id)%>"><%=cinemaHtml(c.libelle)%></option><% } %>
                                </select>
                                <select name="idModePaiement" aria-label="Mode de paiement" required><option value="">Mode</option>
                                    <% for (Choix m : cinemaModes) { %><option value="<%=cinemaHtml(m.id)%>"><%=cinemaHtml(m.libelle)%></option><% } %>
                                </select>
                                <button class="cinema-btn green" type="submit">Valider et encaisser</button>
                            </form>
                            <form method="post" action="<%=cinemaModule%>?but=cinema/cinema-plan.jsp&idSeance=<%=cinemaHtml(r.idSeance)%>">
                                <input type="hidden" name="actionCinema" value="annulerReservation">
                                <input type="hidden" name="idReservation" value="<%=cinemaHtml(r.id)%>">
                                <button class="cinema-btn red" type="submit">Annuler</button>
                            </form>
                            </div>
                        <% } else if ("CONVERTIE".equals(r.statut)) { %>
                            <a href="#cinema-achats">Voir facture réglée</a>
                        <% } %>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table>
        </div>
    </div>

    <div class="cinema-card" id="cinema-achats">
        <h3>Achats, factures et caisse</h3>
        <div style="overflow:auto">
            <table class="cinema-table">
                <thead><tr><th>Achat</th><th>Client / places</th><th>Facture</th><th>Montant</th><th>Payé</th><th>Reste</th><th>Paiement explicite</th></tr></thead>
                <tbody>
                <% for (AchatInfo a : cinemaAchats) { %>
                    <tr>
                        <td><%=cinemaHtml(a.id)%><br><small><%=cinemaDate.format(a.dateAchat)%></small></td>
                        <td><%=cinemaHtml(a.client)%><br><small><%=cinemaHtml(a.places)%></small></td>
                        <td><a href="<%=cinemaModule%>?but=vente/vente-arbiochem-fiche.jsp&id=<%=cinemaHtml(a.idVente)%>"><%=cinemaHtml(a.idVente)%></a></td>
                        <td><%=cinemaNombre.format(a.montant)%></td><td><%=cinemaNombre.format(a.paye)%></td><td><%=cinemaNombre.format(a.reste)%></td>
                        <td>
                        <% if (a.reste.signum() > 0) { %>
                            <form class="cinema-pay" method="post" action="<%=cinemaModule%>?but=cinema/cinema-plan.jsp&idSeance=<%=cinemaHtml(cinemaSeanceId)%>">
                                <input type="hidden" name="actionCinema" value="payer">
                                <input type="hidden" name="idAchat" value="<%=cinemaHtml(a.id)%>">
                                <input type="hidden" name="tokenOperation" value="<%=UUID.randomUUID().toString()%>">
                                <select name="idCaisse" required><option value="">Caisse</option>
                                    <% for (Choix c : cinemaCaisses) { %><option value="<%=cinemaHtml(c.id)%>"><%=cinemaHtml(c.libelle)%></option><% } %>
                                </select>
                                <select name="idModePaiement" required><option value="">Mode</option>
                                    <% for (Choix m : cinemaModes) { %><option value="<%=cinemaHtml(m.id)%>"><%=cinemaHtml(m.libelle)%></option><% } %>
                                </select>
                                <input type="number" name="montantPaiement" min="0.01" step="0.01" max="<%=a.reste%>" value="<%=a.reste%>" required>
                                <button class="cinema-btn" type="submit">Encaisser</button>
                            </form>
                        <% } else { %>
                            Réglée <% if (a.idMvtCaisse != null) { %>— <%=cinemaHtml(a.idMvtCaisse)%><% } %>
                        <% } %>
                        </td>
                    </tr>
                <% } %>
                </tbody>
            </table>
        </div>
    </div>
</div>

<script>
(function () {
    var cases = document.querySelectorAll('#cinemaSelectionForm .cinema-seat-input:not([disabled])');
    var total = document.getElementById('cinemaSelectionTotal');
    var count = document.getElementById('cinemaSelectionCount');
    var reduction = document.getElementById('cinemaSelectionReduction');
    var formatPrix = new Intl.NumberFormat('fr-FR', {maximumFractionDigits: 2});
    var regles = [
        <% for (RemiseInfo r : cinemaRemises) { %>
        {id:'<%=cinemaHtml(r.id)%>',source:'<%=cinemaHtml(r.codeReserve)%>',seuil:<%=r.nombrePlace%>,cible:'<%=cinemaHtml(r.codeRemise)%>',nombre:<%=r.nombrePlaceRemise%>,valeur:<%=r.valeur%>},
        <% } %>
    ];
    regles.sort(function(a,b) { return b.valeur-a.valeur || a.id.localeCompare(b.id); });
    function actualiserCinema() {
        var somme = 0, montantNormal = 0, nombre = 0;
        var choisies = Array.prototype.filter.call(cases,function(p){return p.checked;});
        var prixFinaux = new Map(), dejaRemises = new Set();
        choisies.forEach(function(p){ prixFinaux.set(p,Number(p.dataset.prix || 0)); });
        regles.forEach(function(r){
            var sources = choisies.filter(function(p){return p.dataset.rangee===r.source;}).length;
            var cibles = choisies.filter(function(p){return p.dataset.rangee===r.cible && !dejaRemises.has(p);});
            var autorise = Math.min(cibles.length,Math.floor(sources/r.seuil)*r.nombre);
            for(var i=0;i<autorise;i++){
                var p=cibles[i];
                prixFinaux.set(p,Math.round(Number(p.dataset.prix)*(100-r.valeur))/100);
                dejaRemises.add(p);
            }
        });
        cases.forEach(function (casePlace) {
            var prixNormal=Number(casePlace.dataset.prix || 0);
            var prix=casePlace.checked ? prixFinaux.get(casePlace) : prixNormal;
            var etiquette=casePlace.nextElementSibling.querySelector('.cinema-seat-price');
            if(etiquette) etiquette.textContent=formatPrix.format(prix)+' Ar';
            if (casePlace.checked) { somme += prix; montantNormal += prixNormal; nombre++; }
        });
        total.textContent = formatPrix.format(somme);
        reduction.textContent = formatPrix.format(montantNormal-somme);
        count.textContent = nombre;
    }
    cases.forEach(function (casePlace) { casePlace.addEventListener('change', actualiserCinema); });
    actualiserCinema();
})();
</script>

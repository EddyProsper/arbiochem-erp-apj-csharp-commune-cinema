<%@ page pageEncoding="UTF-8" contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*,java.text.*,java.time.*,java.math.*,ferme.previsionzootechnique.*" %>
<%!
private String h(Object o) {
    if (o == null) return "";
    return String.valueOf(o).replace("&", "&amp;").replace("<", "&lt;")
        .replace(">", "&gt;").replace("\"", "&quot;");
}

private String n(double value) {
    return NumberFormat.getIntegerInstance(Locale.FRANCE).format(Math.round(value));
}

private String v(double value) {
    return value == Math.rint(value) ? Long.toString((long) value) : Double.toString(value);
}

private String ar(BigDecimal value) {
    return NumberFormat.getIntegerInstance(Locale.FRANCE).format(
        value == null ? BigDecimal.ZERO : value.setScale(0, RoundingMode.HALF_UP)
    ) + " Ar";
}

private String sel(String actuel, String choix) {
    return actuel != null && actuel.equals(choix) ? " selected" : "";
}

private int i(String valeur, int defaut) {
    try {
        return Integer.parseInt(valeur);
    } catch (Exception e) {
        return defaut;
    }
}

private double d(String valeur, double defaut) {
    try {
        return Double.parseDouble(valeur.replace(',', '.'));
    } catch (Exception e) {
        return defaut;
    }
}

private java.sql.Date date(String valeur, java.sql.Date defaut) {
    try {
        return java.sql.Date.valueOf(valeur);
    } catch (Exception e) {
        return defaut;
    }
}

private String ds(java.sql.Date valeur) {
    return valeur == null ? "" : valeur.toString();
}

private String remarque(Object valeur) {
    if (valeur == null || String.valueOf(valeur).trim().isEmpty()
            || "null".equalsIgnoreCase(String.valueOf(valeur).trim())) {
        return "-";
    }
    return h(valeur);
}

private String typeEvenement(String type) {
    if (EvenementSimulationZootechnique.MORTALITE.equals(type))
        return "Mortalité de reproductrices";
    if (EvenementSimulationZootechnique.VENTE_REPRODUCTRICE.equals(type))
        return "Vente de reproductrices";
    if (EvenementSimulationZootechnique.ENTREE_REPRODUCTRICE.equals(type))
        return "Entrée de reproductrices";
    if (EvenementSimulationZootechnique.VENTE_POUSSIN.equals(type))
        return "Vente de poussins";
    return h(type);
}

private String lienDetail(String lien, String simulation, int mois) {
    return h(lien)
        + "?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp"
        + "&amp;currentMenu=MNDNPREVZOOSIM"
        + "&amp;idSimulation=" + h(simulation)
        + "&amp;moisDetail=" + mois + "#pzDetailMois";
}

private String lienSuppression(String lien, String simulation, String evenement) {
    return h(lien)
        + "?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp"
        + "&amp;currentMenu=MNDNPREVZOOSIM&amp;action=supprimerEvenement"
        + "&amp;idSimulation=" + h(simulation)
        + "&amp;idEvenement=" + h(evenement);
}

private String lienSuppressionVente(String lien, String simulation, String vente) {
    return h(lien)
        + "?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp"
        + "&amp;currentMenu=MNDNPREVZOOSIM&amp;action=supprimerVenteSimulee"
        + "&amp;idSimulation=" + h(simulation)
        + "&amp;idVenteSimulee=" + h(vente) + "#pzVentesSimulees";
}

private ParametresPrevisionZootechnique lire(javax.servlet.http.HttpServletRequest r) {
    ParametresPrevisionZootechnique p = new ParametresPrevisionZootechnique();
    String mode = r.getParameter("mode");
    p.setMode(mode == null ? ParametresPrevisionZootechnique.MODE_EFFECTIF : mode);
    p.setIdSimulation(r.getParameter("idSimulation"));
    p.setLibelle(r.getParameter("libelle"));
    p.setIdProgramme(r.getParameter("idProgramme"));
    p.setIdLot(r.getParameter("idLot"));
    p.setDateDebut(date(r.getParameter("dateDebut"), null));
    p.setDateFin(date(r.getParameter("dateFin"), null));
    p.setDateEclosion(date(r.getParameter("dateEclosion"), null));
    p.setDateMiseEnParquet(date(r.getParameter("dateMiseEnParquet"), null));
    p.setDateReference(p.getDateDebut());
    p.setEffectifSimulation(d(r.getParameter("effectifSimulation"), 0));
    p.setEffectifMale(i(r.getParameter("effectifMale"), 0));
    p.setBesoinPoussins(d(r.getParameter("besoinPoussins"), 0));
    if (ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode()))
        p.setEffectifSimulation(0);
    if (ParametresPrevisionZootechnique.MODE_EFFECTIF.equals(p.getMode())
            || ParametresPrevisionZootechnique.MODE_SIMULATION.equals(p.getMode()))
        p.setBesoinPoussins(0);
    p.setFrequence(r.getParameter("frequence"));
    p.setIntervalleFrequence(i(r.getParameter("intervalleFrequence"), 1));
    p.setDelaiIncubation(i(r.getParameter("delaiIncubation"), 21));
    p.setDureeVieSemaines(i(r.getParameter("dureeVieSemaines"), 72));
    p.setAnnee(i(r.getParameter("annee"), p.getDateDebut() == null
        ? Calendar.getInstance().get(Calendar.YEAR)
        : p.getDateDebut().toLocalDate().getYear()));
    return p;
}
%>
<%
PrevisionZootechniqueService service = new PrevisionZootechniqueService();
String lien = (String) session.getValue("lien");
String erreur = null;
String message = null;
ResultatPrevisionZootechnique resultat = null;
List<EvenementSimulationZootechnique> evenements =
    new ArrayList<EvenementSimulationZootechnique>();
List<VenteSimulationZootechnique> ventesSimulees =
    new ArrayList<VenteSimulationZootechnique>();

LocalDate aujourdhui = LocalDate.now();
int anneeCourante = aujourdhui.getYear();
ParametresPrevisionZootechnique p = new ParametresPrevisionZootechnique();
p.setMode(ParametresPrevisionZootechnique.MODE_EFFECTIF);
p.setLibelle("Plan de production " + anneeCourante);
p.setIdProgramme("PZISA2026");
p.setDateDebut(java.sql.Date.valueOf(LocalDate.of(anneeCourante, 1, 1)));
p.setDateFin(java.sql.Date.valueOf(LocalDate.of(anneeCourante, 12, 31)));
p.setDateEclosion(java.sql.Date.valueOf(LocalDate.of(anneeCourante - 1, 8, 1)));
p.setDateReference(p.getDateDebut());
p.setBesoinPoussins(1000);
p.setFrequence(ParametresPrevisionZootechnique.FREQUENCE_SEMAINE);
p.setIntervalleFrequence(1);
p.setDelaiIncubation(21);
p.setDureeVieSemaines(72);
p.setAnnee(anneeCourante);

try {
    String action = request.getParameter("action");
    String id = request.getParameter("idSimulation");
    if ("enregistrer".equals(action)) {
        p = lire(request);
        if (ParametresPrevisionZootechnique.MODE_LOT.equals(p.getMode())) {
            resultat = service.calculer(p);
        } else {
            id = service.enregistrerSimulation(p);
            p = service.chargerSimulation(id);
            resultat = service.calculer(p);
            message = "Simulation enregistrée et recalculée";
        }
    } else if ("ajouterEvenement".equals(action)) {
        service.ajouterEvenement(
            id,
            date(request.getParameter("dateEvenement"), null),
            request.getParameter("typeEvenement"),
            d(request.getParameter("qteEvenement"), 0),
            request.getParameter("remarqueEvenement")
        );
        p = service.chargerSimulation(id);
        resultat = service.calculer(p);
        message = "Événement ajouté : les périodes futures ont été recalculées";
    } else if ("supprimerEvenement".equals(action)) {
        service.supprimerEvenement(id, request.getParameter("idEvenement"));
        p = service.chargerSimulation(id);
        resultat = service.calculer(p);
        message = "Événement supprimé : simulation recalculée";
    } else if ("ajouterVenteSimulee".equals(action)) {
        service.ajouterVenteSimulee(
            id,
            date(request.getParameter("dateVenteSimulee"), null),
            request.getParameter("idClientVente"),
            d(request.getParameter("qtePouletsVente"), 0),
            d(request.getParameter("qteOeufsVente"), 0),
            BigDecimal.valueOf(d(request.getParameter("prixPouletVente"), 0)),
            BigDecimal.valueOf(d(request.getParameter("prixOeufVente"), 0)),
            request.getParameter("remarqueVente")
        );
        p = service.chargerSimulation(id);
        resultat = service.calculer(p);
        message = "Vente client simulee : FIFO/LIFO, avoir et previsions recalcules";
    } else if ("supprimerVenteSimulee".equals(action)) {
        service.supprimerVenteSimulee(id, request.getParameter("idVenteSimulee"));
        p = service.chargerSimulation(id);
        resultat = service.calculer(p);
        message = "Vente simulee supprimee : calendrier recalcule";
    } else if (id != null && !id.isEmpty()) {
        p = service.chargerSimulation(id);
        resultat = service.calculer(p);
    }
    if (p.getIdSimulation() != null) {
        evenements = service.listerEvenements(p.getIdSimulation());
        ventesSimulees = service.listerVentesSimulees(p.getIdSimulation());
    }
} catch (Exception e) {
    e.printStackTrace();
    erreur = e.getMessage();
    String idErreur = request.getParameter("idSimulation");
    if (idErreur != null && !idErreur.isEmpty()) {
        try {
            p = service.chargerSimulation(idErreur);
            resultat = service.calculer(p);
            evenements = service.listerEvenements(idErreur);
            ventesSimulees = service.listerVentesSimulees(idErreur);
        } catch (Exception ignore) { }
    }
}

List<String[]> programmes = new ArrayList<String[]>();
List<String[]> lots = new ArrayList<String[]>();
List<String[]> simulations = new ArrayList<String[]>();
List<String[]> clients = new ArrayList<String[]>();
try {
    programmes = service.listerProgrammes();
} catch (Exception e) {
    if (erreur == null) erreur = "Programmes : " + e.getMessage();
}
try {
    lots = service.listerLots();
} catch (Exception e) {
    if (erreur == null) erreur = "Lots : " + e.getMessage();
}
try {
    simulations = service.listerSimulations();
} catch (Exception e) {
    if (erreur == null) erreur = "Simulations : " + e.getMessage();
}
try {
    clients = service.listerClients();
} catch (Exception e) {
    if (erreur == null) erreur = "Clients : " + e.getMessage();
}
int moisDetail = i(request.getParameter("moisDetail"), 0);
%>
<style>
.pz-wrap { padding: 18px; }
.pz-panel { background: #fff; border: 1px solid #d9e1ec; border-radius: 12px; padding: 18px; margin-bottom: 18px; }
.pz-grid { display: grid; grid-template-columns: repeat(4, minmax(180px, 1fr)); gap: 14px; }
.pz-field label { display: block; font-weight: 600; margin-bottom: 6px; }
.pz-field input, .pz-field select {
    width: 100%; height: 40px; border: 1px solid #cbd5e1; border-radius: 6px; padding: 7px 10px;
}
.pz-span { grid-column: 1 / -1; }
.pz-actions { grid-column: 1 / -1; display: flex; gap: 10px; flex-wrap: wrap; }
.pz-btn {
    display: inline-flex; justify-content: center; align-items: center; min-height: 40px;
    background: #2468d8; color: #fff !important; border: 0; border-radius: 6px;
    padding: 10px 18px; text-decoration: none !important; white-space: nowrap;
}
.pz-btn:disabled { opacity: .7; cursor: wait; }
.pz-btn-secondary { background: #64748b; }
.pz-btn-danger { background: #dc4738; }
.pz-info { background: #eef6ff; border: 1px solid #bfdbfe; border-radius: 7px; padding: 11px; color: #334155; }
.pz-progress { display: none; align-items: center; color: #2468d8; font-weight: 600; }
.pz-ok { background: #dcfce7; border: 1px solid #4ade80; padding: 10px; border-radius: 7px; margin-bottom: 14px; }
.pz-error { background: #fee2e2; border: 1px solid #ef4444; color: #991b1b; padding: 11px; border-radius: 7px; margin-bottom: 14px; }
.pz-warn { background: #fff7db; border: 1px solid #f0cb58; padding: 10px; border-radius: 7px; margin: 8px 0; }
.pz-cards { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; }
.pz-card { background: #f3f7fd; border-left: 4px solid #2468d8; border-radius: 8px; padding: 11px; }
.pz-card small { display: block; color: #64748b; }
.pz-card strong { font-size: 18px; }
.pz-table-wrap { overflow: auto; max-height: 600px; }
.pz-table { width: 100%; border-collapse: collapse; white-space: nowrap; }
.pz-table th { position: sticky; top: 0; background: #eaf1fb; z-index: 1; }
.pz-table th, .pz-table td { border: 1px solid #d8e0eb; padding: 8px; text-align: right; }
.pz-table th:first-child, .pz-table td:first-child { text-align: left; }
.pz-month { font-weight: 700; color: #2468d8; }
.target-zone, .effectif-zone, .lot-zone { display: none; }
.pz-calendar-controls { display: flex; align-items: end; gap: 12px; flex-wrap: wrap; margin: 14px 0; }
.pz-calendar-controls label { font-weight: 600; display: block; margin-bottom: 5px; }
.pz-calendar-controls select {
    height: 38px; min-width: 155px; border: 1px solid #cbd5e1; border-radius: 6px; padding: 6px;
}
.pz-calendar-help { color: #64748b; font-size: 13px; margin: 6px 0 12px; }
.pz-calendar-wrap { overflow: auto; max-height: 72vh; border: 1px solid #cbd5e1; }
.pz-calendar { border-collapse: collapse; white-space: nowrap; font-size: 12px; }
.pz-calendar th, .pz-calendar td { border: 1px solid #cbd5e1; padding: 6px 8px; }
.pz-calendar thead th { position: sticky; top: 0; background: #eaf1fb; z-index: 3; text-align: center; }
.pz-calendar .pz-calendar-day {
    position: sticky; left: 0; min-width: 52px; background: #f8fafc;
    z-index: 2; text-align: center; font-weight: 600;
}
.pz-calendar thead .pz-calendar-day { z-index: 4; }
.pz-calendar-date { min-width: 55px; text-align: center; }
.pz-calendar-value { min-width: 108px; text-align: right; }
.pz-calendar-sunday { background: #ffe1e1; }
.pz-calendar-event { box-shadow: inset 0 -3px #e59b2e; }
.pz-calendar .pz-calendar-total { background: #eef6ff; font-weight: 700; }
.pz-calendar-empty { color: #94a3b8; }
.pz-calendar a { color: #2468d8; text-decoration: underline; }
@media (max-width: 1150px) {
    .pz-grid { grid-template-columns: repeat(2, 1fr); }
    .pz-cards { grid-template-columns: repeat(2, 1fr); }
}
@media (max-width: 650px) {
    .pz-grid, .pz-cards { grid-template-columns: 1fr; }
    .pz-btn { width: 100%; }
}
</style>
<div class="content-wrapper pz-wrap">
    <h1>Simulation zootechnique et calendrier annuel</h1>
    <% if (erreur != null) { %>
        <div class="pz-error"><strong>Erreur :</strong> <%=h(erreur)%></div>
    <% } %>
    <% if (message != null) { %>
        <div class="pz-ok"><%=h(message)%></div>
    <% } %>
 <div class="pz-panel">
  <div class="pz-grid">
   <div class="pz-field">
    <label>Rouvrir une simulation</label>
    <select id="simulationExistante">
     <option value="">-- nouvelle simulation --</option>
     <% for (String[] s : simulations) { %>
      <option value="<%=h(s[0])%>"<%=sel(p.getIdSimulation(), s[0])%>>
       <%=h(s[0])%> — <%=h(s[1])%> — <%=h(s[3])%>
      </option>
     <% } %>
    </select>
   </div>
   <div class="pz-actions" style="grid-column:auto">
    <button type="button" class="pz-btn pz-btn-secondary" onclick="ouvrirSimulation()">Ouvrir</button>
   </div>
  </div>
 </div>
 <div class="pz-panel">
  <form id="pzSimulationForm" method="post"
        action="<%=request.getContextPath()%>/pages/module.jsp#pzResultats"
        onsubmit="return preparerCalcul(this)">
   <input type="hidden" name="but"
          value="ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp">
   <input type="hidden" name="currentMenu" value="MNDNPREVZOOSIM">
   <input type="hidden" name="action" value="enregistrer">
   <input type="hidden" name="idSimulation" value="<%=h(p.getIdSimulation())%>">
   <div class="pz-grid">
    <div class="pz-field"><label>Nom de la simulation</label><input name="libelle" value="<%=h(p.getLibelle())%>" required></div>
    <div class="pz-field">
     <label>Mode de calcul</label>
     <select name="mode" id="mode" onchange="zonesMode()">
      <option value="OBJECTIF_POUSSINS"<%=sel(p.getMode(), "OBJECTIF_POUSSINS")%>>A — Objectif de poussins</option>
      <option value="EFFECTIF_INITIAL"<%=sel(p.getMode(), "EFFECTIF_INITIAL")%>>B — Effectif initial</option>
      <option value="LOT_REEL"<%=sel(p.getMode(), "LOT_REEL")%>>Complément — Lot réel</option>
     </select>
    </div>
    <div class="pz-field simulation-zone">
     <label>Programme / souche / couverture</label>
     <select name="idProgramme">
      <% for (String[] x : programmes) { %>
       <option value="<%=h(x[0])%>"<%=sel(p.getIdProgramme(), x[0])%>>
        <%=h(x[1])%> — <%=h(x[3])%>
       </option>
      <% } %>
     </select>
    </div>
    <div class="pz-field lot-zone">
     <label>Lot réel validé</label>
     <select name="idLot">
      <option value="">-- choisir --</option>
      <% for (String[] x : lots) { %>
       <option value="<%=h(x[0])%>"<%=sel(p.getIdLot(), x[0])%>>
        <%=h(x[1])%> — <%=h(x[2])%>
       </option>
      <% } %>
     </select>
    </div>
    <div class="pz-field target-zone"><label>Poussins souhaités à chaque échéance</label><input type="number" min="1" step="1" name="besoinPoussins" value="<%=v(p.getBesoinPoussins())%>"></div>
    <div class="pz-field effectif-zone">
     <label>Femelles productrices initiales</label>
     <input type="number" min="1" step="1" name="effectifSimulation" required
            value="<%=p.getEffectifSimulation() > 0 ? v(p.getEffectifSimulation()) : ""%>">
    </div>
    <div class="pz-field effectif-zone">
     <label>Mâles vivants (exclus de la ponte)</label>
     <input type="number" min="0" step="1" name="effectifMale"
            value="<%=p.getEffectifMale()%>">
    </div>
    <div class="pz-field simulation-zone"><label>Date de naissance des reproductrices (détermine leur âge)</label><input type="date" name="dateEclosion" value="<%=ds(p.getDateEclosion())%>"></div>
    <div class="pz-field effectif-zone"><label>Date de mise en parquet</label><input type="date" name="dateMiseEnParquet" value="<%=ds(p.getDateMiseEnParquet())%>"></div>
    <div class="pz-field simulation-zone"><label>Début des besoins</label><input type="date" name="dateDebut" value="<%=ds(p.getDateDebut())%>"></div>
    <div class="pz-field simulation-zone"><label>Fin de planification</label><input type="date" name="dateFin" value="<%=ds(p.getDateFin())%>"></div>
    <div class="pz-field simulation-zone">
     <label>Fréquence du besoin</label>
     <select name="frequence">
      <option value="JOUR"<%=sel(p.getFrequence(), "JOUR")%>>Tous les N jours</option>
      <option value="SEMAINE"<%=sel(p.getFrequence(), "SEMAINE")%>>Toutes les N semaines</option>
      <option value="MOIS"<%=sel(p.getFrequence(), "MOIS")%>>Tous les N mois calendaires</option>
     </select>
    </div>
    <div class="pz-field simulation-zone"><label>Valeur de N</label><input type="number" min="1" name="intervalleFrequence" value="<%=p.getIntervalleFrequence()%>"></div>
    <div class="pz-field simulation-zone"><label>Délai d'incubation (jours)</label><input type="number" min="1" max="100" name="delaiIncubation" value="<%=p.getDelaiIncubation()%>"></div>
    <div class="pz-field simulation-zone"><label>Durée de vie des reproductrices (semaines)</label><input type="number" min="1" max="1000" name="dureeVieSemaines" value="<%=p.getDureeVieSemaines()%>"></div>
    <div class="pz-field lot-zone"><label>Année du calendrier</label><input type="number" min="2000" max="2100" name="annee" value="<%=p.getAnnee()%>"></div>
    <div class="pz-help pz-span simulation-zone pz-info">
     <strong>Chaîne calculée :</strong> ponte → œufs incubables → incubation → éclosion
     après le délai configuré → poussins disponibles → comparaison au besoin.
     Aucun mouvement réel n'est créé.
    </div>
    <% if ("PZISA2026".equals(p.getIdProgramme())) { %>
    <div class="pz-help pz-span simulation-zone pz-info">
     <strong>ISA Brown (données du professeur) :</strong> aucune ponte avant la
     semaine 21, puis 1 œuf par reproductrice vivante et par jour jusqu'à la
     semaine 72. Incubation : 21 jours ; éclosion : 100 %.
     Le PDF ne fournit pas de mortalité automatique : ajoutez les décès
     datés dans les événements hypothétiques. Les œufs déjà incubés
     continuent d'éclore après le décès d'une reproductrice.
    </div>
    <% } %>
    <div class="pz-actions">
     <button id="pzCalculer" class="pz-btn" type="submit" form="pzSimulationForm">
      <%=ParametresPrevisionZootechnique.MODE_LOT.equals(p.getMode())
          ? "Calculer le lot" : "Enregistrer et calculer"%>
     </button>
     <span id="pzProgress" class="pz-progress">Calcul en cours...</span>
     <a class="pz-btn pz-btn-secondary simulation-zone"
        href="<%=h(lien)%>?but=ferme/programme/programmezoo-liste.jsp">
      Configurer les programmes et taux
     </a>
    </div>
   </div>
  </form>
 </div>
 <% if (resultat != null) { %>
 <div class="pz-panel" id="pzResultats">
  <h2><%=h(p.getLibelle())%></h2>
  <p>
   <strong>Programme :</strong> <%=h(resultat.getProgrammeLibelle())%> —
   <strong>Souche :</strong> <%=h(resultat.getSoucheLibelle())%>
  </p>
  <% for (String avertissement : resultat.getAvertissements()) { %>
   <div class="pz-warn"><%=h(avertissement)%></div>
  <% } %>
  <div class="pz-cards">
   <div class="pz-card">
    <small><%=ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode())
        ? "Reproductrices initiales nécessaires" : "Reproductrices initiales"%></small>
    <strong><%=n(resultat.getEffectifInitialNecessaire())%></strong>
   </div>
   <% if (!ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode())) { %>
   <div class="pz-card">
    <small>Mâles initiaux (hors production)</small>
    <strong><%=p.getEffectifMale()%></strong>
   </div>
   <div class="pz-card">
    <small>Effectif vivant initial total</small>
    <strong><%=n(p.getEffectifVivantInitial())%></strong>
   </div>
   <% } %>
   <div class="pz-card">
    <small>Reproductrices disponibles fin</small>
    <strong><%=n(resultat.getEffectifFinal())%></strong>
   </div>
   <div class="pz-card">
    <small>Mortalités saisies</small>
    <strong><%=n(resultat.getTotalMortaliteReelle())%></strong>
   </div>
   <div class="pz-card">
    <small>Fin de vie théorique (<%=p.getDureeVieSemaines()%> semaines)</small>
    <strong><%=n(resultat.getTotalFinVieTheorique())%></strong>
   </div>
   <div class="pz-card">
    <small>Reproductrices vendues</small>
    <strong><%=n(resultat.getTotalVentes())%></strong>
   </div>
   <div class="pz-card">
    <small>Œufs prévus</small>
    <strong><%=n(resultat.getTotalOeufs())%></strong>
   </div>
   <div class="pz-card">
    <small>Œufs à incuber</small>
    <strong><%=n(resultat.getTotalOac())%></strong>
   </div>
   <div class="pz-card">
    <small>Poussins éclos (brut)</small>
    <strong><%=n(resultat.getTotalPoussins())%></strong>
   </div>
   <div class="pz-card">
    <small>Poussins vendus</small>
    <strong><%=n(resultat.getTotalVentePoussins())%></strong>
   </div>
   <div class="pz-card">
    <small>Besoins demandés</small>
    <strong><%=n(resultat.getTotalBesoin())%></strong>
   </div>
   <div class="pz-card">
    <small>Poussins disponibles fin</small>
    <strong><%=n(resultat.getStockPoussinsFinal())%></strong>
   </div>
   <div class="pz-card">
    <small>Stock d'œufs disponible fin</small>
    <strong><%=n(resultat.getStockOeufsFinal())%></strong>
   </div>
   <div class="pz-card">
    <small>Écart aux échéances</small>
    <strong><%=n(resultat.getTotalEcart())%></strong>
   </div>
  </div>
 </div>
 <% if (p.getIdSimulation() != null) { %>
 <div class="pz-panel" id="pzVentesSimulees">
  <h2>Simuler une vente client</h2>
  <p class="pz-info">
   Opération isolée : poulets prélevés en FIFO, œufs en LIFO et avoir
   calculé sans facture, paiement, caisse ni mouvement de stock réel.
  </p>
  <form method="post" action="<%=request.getContextPath()%>/pages/module.jsp#pzVentesSimulees">
   <input type="hidden" name="but"
          value="ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp">
   <input type="hidden" name="currentMenu" value="MNDNPREVZOOSIM">
   <input type="hidden" name="action" value="ajouterVenteSimulee">
   <input type="hidden" name="idSimulation" value="<%=h(p.getIdSimulation())%>">
   <div class="pz-grid">
    <div class="pz-field">
     <label>Date de vente</label>
     <input type="date" name="dateVenteSimulee" min="<%=ds(p.getDateDebut())%>"
            max="<%=ds(p.getDateFin())%>" value="<%=ds(p.getDateDebut())%>"
            onchange="mettreAJourStockVente()" required>
    </div>
    <div class="pz-field">
     <label>Client</label>
     <select name="idClientVente" required>
      <option value="">-- choisir --</option>
      <% for (String[] client : clients) { %>
       <option value="<%=h(client[0])%>">
        <%=h(client[1])%> — plafond avoir <%=h(client[2])%> %
       </option>
      <% } %>
     </select>
    </div>
    <div class="pz-field">
     <label>Quantité de poulets</label>
     <input type="number" min="0" step="0.01" name="qtePouletsVente" value="0" required>
    </div>
    <div class="pz-field">
     <label>Prix unitaire poulet (Ar)</label>
     <input type="number" min="0" step="0.01" name="prixPouletVente" value="0" required>
    </div>
    <div class="pz-field">
     <label>Quantité d'œufs</label>
     <input type="number" min="0" step="0.01" name="qteOeufsVente" value="0" required>
    </div>
    <div class="pz-field">
     <label>Prix unitaire œuf (Ar)</label>
     <input type="number" min="0" step="0.01" name="prixOeufVente" value="0" required>
    </div>
    <div class="pz-field">
     <label>Remarque</label>
     <input name="remarqueVente">
    </div>
    <div class="pz-info pz-span">
     Stock total d'œufs réellement disponible à la date choisie :
     <strong id="pzStockOeufsDate">0</strong>
    </div>
    <div class="pz-actions">
     <button class="pz-btn" type="submit">Simuler la vente et recalculer</button>
    </div>
   </div>
  </form>
  <% if (!ventesSimulees.isEmpty()) { %>
   <h3>Historique des ventes simulées</h3>
   <div class="pz-table-wrap">
    <table class="pz-table">
     <thead>
      <tr>
       <th>Date / client</th><th>Poulets avant → après</th>
       <th>Œufs avant → après</th><th>Lots prélevés</th>
       <th>Montant</th><th>Avoir simulé</th><th>Net</th><th>Action</th>
      </tr>
     </thead>
     <tbody>
      <% for (VenteSimulationZootechnique venteSimulee : ventesSimulees) { %>
       <tr>
        <td><%=venteSimulee.getDateVente()%><br><%=h(venteSimulee.getClientLibelle())%></td>
        <td><%=n(venteSimulee.getPouletsAvant())%> → <%=n(venteSimulee.getPouletsApres())%></td>
        <td><%=n(venteSimulee.getOeufsAvant())%> → <%=n(venteSimulee.getOeufsApres())%></td>
        <td style="text-align:left">
         <% for (VenteSimulationZootechnique.Prelevement lot : venteSimulee.getPrelevements()) { %>
          <div>
           <%=h(lot.getTypeStock())%> — <%=h(lot.getReferenceLot())%>
           <% if (lot.getDateLot() != null) { %> (<%=lot.getDateLot()%>)<% } %>
           : <%=VenteSimulationZootechnique.LOT_AVOIR.equals(lot.getTypeStock())
               ? ar(lot.getMontant()) : n(lot.getQuantite())%>
          </div>
         <% } %>
        </td>
        <td><%=ar(venteSimulee.getMontantTotal())%></td>
        <td><%=ar(venteSimulee.getMontantAvoir())%></td>
        <td><%=ar(venteSimulee.getNetAPayer())%></td>
        <td>
         <a class="pz-btn pz-btn-danger"
            href="<%=lienSuppressionVente(lien, p.getIdSimulation(), venteSimulee.getId())%>">
          Supprimer
         </a>
        </td>
       </tr>
      <% } %>
     </tbody>
    </table>
   </div>
  <% } %>
 </div>
 <div class="pz-panel" id="pzEvenements">
  <h2>Événements hypothétiques</h2>
  <form method="post" action="<%=request.getContextPath()%>/pages/module.jsp#pzEvenements">
   <input type="hidden" name="but"
          value="ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp">
   <input type="hidden" name="currentMenu" value="MNDNPREVZOOSIM">
   <input type="hidden" name="action" value="ajouterEvenement">
   <input type="hidden" name="idSimulation" value="<%=h(p.getIdSimulation())%>">
   <div class="pz-grid">
    <div class="pz-field">
     <label>Date</label>
     <input type="date" name="dateEvenement" min="<%=ds(p.getDateDebut())%>"
            max="<%=ds(p.getDateFin())%>" required>
    </div>
    <div class="pz-field">
     <label>Type</label>
     <select name="typeEvenement">
      <option value="MORTALITE_REPRODUCTRICE">Mortalité de reproductrices</option>
      <option value="VENTE_REPRODUCTRICE">Vente de reproductrices</option>
      <option value="ENTREE_REPRODUCTRICE">Entrée de reproductrices</option>
      <option value="VENTE_POUSSIN">Vente de poussins</option>
     </select>
    </div>
    <div class="pz-field">
     <label>Quantité</label>
     <input type="number" min="0.01" step="0.01" name="qteEvenement" required>
    </div>
    <div class="pz-field">
     <label>Remarque</label>
     <input name="remarqueEvenement">
    </div>
    <div class="pz-actions">
     <button class="pz-btn" type="submit">Ajouter et recalculer</button>
    </div>
   </div>
  </form>
  <% if (!evenements.isEmpty()) { %>
   <div class="pz-table-wrap">
    <table class="pz-table">
     <thead>
      <tr><th>Date</th><th>Type</th><th>Quantité</th><th>Remarque</th><th>Action</th></tr>
     </thead>
     <tbody>
      <% for (EvenementSimulationZootechnique e : evenements) { %>
       <tr>
        <td><%=e.getDaty()%></td>
        <td><%=typeEvenement(e.getTypeEvenement())%></td>
        <td><%=n(e.getQte())%></td>
        <td><%=remarque(e.getRemarque())%></td>
        <td>
         <a class="pz-btn pz-btn-danger"
            href="<%=lienSuppression(lien, p.getIdSimulation(), e.getId())%>">
          Supprimer
         </a>
        </td>
       </tr>
      <% } %>
     </tbody>
    </table>
   </div>
  <% } %>
 </div>
 <% } %>
 <%
 Map<LocalDate, LignePrevisionZootechnique> joursCalendrier =
     new HashMap<LocalDate, LignePrevisionZootechnique>();
 List<YearMonth> moisCalendrier = new ArrayList<YearMonth>();
 if (!resultat.getJours().isEmpty()) {
     for (LignePrevisionZootechnique jour : resultat.getJours()) {
         joursCalendrier.put(jour.getDateDebut().toLocalDate(), jour);
     }
     YearMonth premier = YearMonth.from(resultat.getJours().get(0).getDateDebut().toLocalDate());
     YearMonth dernier = YearMonth.from(
         resultat.getJours().get(resultat.getJours().size() - 1).getDateDebut().toLocalDate()
     );
     for (YearMonth courant = premier; !courant.isAfter(dernier);
             courant = courant.plusMonths(1)) {
         moisCalendrier.add(courant);
     }
 }
 String[] joursCourts = {"Lun.", "Mar.", "Mer.", "Jeu.", "Ven.", "Sam.", "Dim."};
 DateFormatSymbols nomsMois = new DateFormatSymbols(Locale.FRENCH);
 %>
 <div class="pz-panel" id="pzCalendrier">
  <h2>Calendrier journalier des prévisions</h2>
  <div class="pz-calendar-controls">
   <div>
    <label for="pzMoisDebut">Mois &amp; année début</label>
    <select id="pzMoisDebut">
     <% for (YearMonth m : moisCalendrier) { %>
      <option value="<%=m%>">
       <%=h(nomsMois.getMonths()[m.getMonthValue() - 1])%> <%=m.getYear()%>
      </option>
     <% } %>
    </select>
   </div>
   <div>
    <label for="pzMoisFin">Mois &amp; année fin</label>
    <select id="pzMoisFin">
     <% for (YearMonth m : moisCalendrier) { %>
      <option value="<%=m%>"<%=m.equals(moisCalendrier.get(moisCalendrier.size() - 1))
          ? " selected" : ""%>>
       <%=h(nomsMois.getMonths()[m.getMonthValue() - 1])%> <%=m.getYear()%>
      </option>
     <% } %>
    </select>
   </div>
   <div>
    <label for="pzMesure">Valeur affichée</label>
    <select id="pzMesure">
     <option value="poussins">Poussins éclos</option>
     <option value="disponibles">Poussins disponibles fin</option>
     <option value="reproductrices">Reproductrices fin</option>
     <option value="oeufs">Œufs prévus</option>
     <option value="stockoeufs">Stock d'œufs fin</option>
     <option value="ventesoeufs">Œufs vendus (LIFO)</option>
     <option value="ventespoulets">Poulets vendus (FIFO)</option>
     <option value="mortalite">Mortalité</option>
     <option value="finvie">Fin de vie théorique</option>
     <option value="ventes">Ventes de poussins</option>
     <option value="besoin">Besoin en poussins</option>
    </select>
   </div>
   <button type="button" class="pz-btn" onclick="afficherCalendrier()">Afficher</button>
  </div>
  <p class="pz-calendar-help">
   Chaque colonne montre la date et la valeur du jour. Les dimanches sont roses ;
   le trait orange signale un événement hypothétique. Le tableau défile horizontalement.
  </p>
  <div class="pz-calendar-wrap">
   <table class="pz-calendar" id="pzCalendarTable">
    <thead>
     <tr>
      <th class="pz-calendar-day">Jours</th>
      <% for (YearMonth m : moisCalendrier) { %>
       <th class="pz-calendar-month" data-month="<%=m%>">DATE</th>
       <th class="pz-calendar-month" data-month="<%=m%>">
        <%=h(nomsMois.getMonths()[m.getMonthValue() - 1].toUpperCase(Locale.FRENCH))%>
        <%=m.getYear()%>
       </th>
      <% } %>
     </tr>
    </thead>
    <tbody>
     <% for (int numero = 1; numero <= 31; numero++) { %>
      <tr>
       <th class="pz-calendar-day"><%=numero%></th>
       <% for (YearMonth m : moisCalendrier) {
           LocalDate jour = numero <= m.lengthOfMonth() ? m.atDay(numero) : null;
           LignePrevisionZootechnique ligne = jour == null ? null : joursCalendrier.get(jour);
           boolean dimanche = jour != null && jour.getDayOfWeek() == DayOfWeek.SUNDAY;
           boolean evenement = false;
           if (jour != null) {
               for (EvenementSimulationZootechnique ev : evenements) {
                   if (ev.getDaty() != null && jour.equals(ev.getDaty().toLocalDate())) {
                       evenement = true;
                       break;
                   }
               }
           }
           String classe = (dimanche ? " pz-calendar-sunday" : "")
               + (evenement ? " pz-calendar-event" : "");
       %>
        <td class="pz-calendar-date pz-calendar-month<%=classe%>" data-month="<%=m%>">
         <%=ligne == null ? "-" : joursCourts[jour.getDayOfWeek().getValue() - 1]%>
        </td>
        <td class="pz-calendar-value pz-calendar-month<%=classe%>"
            data-month="<%=m%>"
            <% if (ligne != null) { %>
             data-poussins="<%=n(ligne.getPoussinsPrevus())%>"
             data-disponibles="<%=n(ligne.getStockPoussinsFin())%>"
             data-reproductrices="<%=n(ligne.getEffectifFin())%>"
             data-oeufs="<%=n(ligne.getOeufsPrevus())%>"
             data-stockoeufs="<%=n(ligne.getStockOeufsFin())%>"
             data-ventesoeufs="<%=n(ligne.getVenteOeufsSimulee())%>"
             data-ventespoulets="<%=n(ligne.getVentePouletsSimulee())%>"
             data-mortalite="<%=n(ligne.getMortaliteReelle() + ligne.getMortaliteTheorique())%>"
             data-finvie="<%=n(ligne.getFinVieTheorique())%>"
             data-ventes="<%=n(ligne.getVentePoussins())%>"
             data-besoin="<%=n(ligne.getBesoinPoussins())%>"
             title="<%=jour%><%=evenement ? " — Événement hypothétique" : ""%>"
            <% } %>>
         <% if (ligne == null) { %>
          <span class="pz-calendar-empty">-</span>
         <% } else if (p.getIdSimulation() != null) { %>
          <a href="<%=lienDetail(lien, p.getIdSimulation(), m.getMonthValue())%>">
           <%=n(ligne.getPoussinsPrevus())%>
          </a>
         <% } else { %>
          <span><%=n(ligne.getPoussinsPrevus())%></span>
         <% } %>
        </td>
       <% } %>
      </tr>
     <% } %>
    </tbody>
    <tfoot>
     <tr>
      <th class="pz-calendar-day pz-calendar-total" id="pzCalendarTotalLabel">
       Total du mois
      </th>
      <% for (YearMonth m : moisCalendrier) {
          LignePrevisionZootechnique cumul = null;
          for (LignePrevisionZootechnique ligne : resultat.getMois()) {
              if (YearMonth.from(ligne.getDateDebut().toLocalDate()).equals(m)) {
                  cumul = ligne;
                  break;
              }
          }
      %>
       <td class="pz-calendar-month pz-calendar-total" data-month="<%=m%>" colspan="2"
           <% if (cumul != null) { %>
            data-poussins="<%=n(cumul.getPoussinsPrevus())%>"
            data-oeufs="<%=n(cumul.getOeufsPrevus())%>"
            data-stockoeufs="<%=n(cumul.getStockOeufsFin())%>"
            data-ventesoeufs="<%=n(cumul.getVenteOeufsSimulee())%>"
            data-ventespoulets="<%=n(cumul.getVentePouletsSimulee())%>"
            data-mortalite="<%=n(cumul.getMortaliteReelle() + cumul.getMortaliteTheorique())%>"
            data-finvie="<%=n(cumul.getFinVieTheorique())%>"
            data-ventes="<%=n(cumul.getVentePoussins())%>"
            data-besoin="<%=n(cumul.getBesoinPoussins())%>"
            data-disponibles="<%=n(cumul.getStockPoussinsFin())%>"
            data-reproductrices="<%=n(cumul.getEffectifFin())%>"
           <% } %>>
        <%=cumul == null ? "-" : n(cumul.getPoussinsPrevus())%>
       </td>
      <% } %>
     </tr>
    </tfoot>
   </table>
  </div>
 </div>
 <div class="pz-panel">
  <h2>Récapitulatif mensuel — cliquez sur un mois</h2>
  <div class="pz-table-wrap">
   <table class="pz-table">
    <thead>
     <tr>
      <th>Mois</th>
      <th>Reproductrices fin</th>
      <th>Œufs</th>
      <th>Stock œufs fin</th>
      <th>Ventes œufs LIFO</th>
      <th>Œufs à incuber</th>
      <th>Poussins éclos</th>
      <th>Ventes poussins</th>
      <th>Ventes poulets FIFO</th>
      <th>Poussins disponibles fin</th>
      <th>Besoins</th>
      <th>Écart</th>
      <th>Mortalité</th>
      <th>Fin de vie théorique</th>
      <th>Ventes reproductrices</th>
     </tr>
    </thead>
    <tbody>
     <% for (LignePrevisionZootechnique ligne : resultat.getMois()) {
         int mois = ligne.getDateDebut().toLocalDate().getMonthValue();
     %>
      <tr>
       <td>
        <% if (p.getIdSimulation() != null) { %>
         <a class="pz-month"
            href="<%=lienDetail(lien, p.getIdSimulation(), mois)%>">
          <%=h(ligne.getLibelle())%>
         </a>
        <% } else { %>
         <%=h(ligne.getLibelle())%>
        <% } %>
       </td>
       <td><%=n(ligne.getEffectifFin())%></td>
       <td><%=n(ligne.getOeufsPrevus())%></td>
       <td><%=n(ligne.getStockOeufsFin())%></td>
       <td><%=n(ligne.getVenteOeufsSimulee())%></td>
       <td><%=n(ligne.getOeufsACouver())%></td>
       <td><%=n(ligne.getPoussinsPrevus())%></td>
       <td><%=n(ligne.getVentePoussins())%></td>
       <td><%=n(ligne.getVentePouletsSimulee())%></td>
       <td><%=n(ligne.getStockPoussinsFin())%></td>
       <td><%=n(ligne.getBesoinPoussins())%></td>
       <td><%=n(ligne.getEcartPoussins())%></td>
       <td><%=n(ligne.getMortaliteTheorique() + ligne.getMortaliteReelle())%></td>
       <td><%=n(ligne.getFinVieTheorique())%></td>
       <td><%=n(ligne.getVentes())%></td>
      </tr>
     <% } %>
    </tbody>
   </table>
  </div>
 </div>
 <% if (moisDetail > 0) { %>
 <div class="pz-panel" id="pzDetailMois">
  <h2>Détail du mois <%=moisDetail%></h2>
  <div class="pz-table-wrap">
   <table class="pz-table">
    <thead>
     <tr>
      <th>Date</th>
      <th>Âge (sem.)</th>
      <th>Reproductrices</th>
      <th>Œufs</th>
      <th>Œufs mis en incubation</th>
      <th>Éclosion prévue</th>
      <th>Incubation d'origine</th>
      <th>Poussins éclos</th>
      <th>Vente poussins</th>
      <th>Disponibles fin</th>
      <th>Besoin</th>
      <th>Écart</th>
      <th>Mortalité</th>
      <th>Fin de vie théorique</th>
      <th>Vente repro.</th>
     </tr>
    </thead>
    <tbody>
     <% for (LignePrevisionZootechnique ligne : resultat.getJours()) {
         if (ligne.getDateDebut().toLocalDate().getMonthValue() != moisDetail) continue;
         LocalDate eclosion = ligne.getDateDebut().toLocalDate()
             .plusDays(p.getDelaiIncubation());
         LocalDate origine = ligne.getDateDebut().toLocalDate()
             .minusDays(p.getDelaiIncubation());
     %>
      <tr>
       <td><%=ligne.getDateDebut()%></td>
       <td><%=ligne.getAgeSemaineDebut()%></td>
       <td><%=n(ligne.getEffectifFin())%></td>
       <td><%=n(ligne.getOeufsPrevus())%></td>
       <td><%=n(ligne.getOeufsACouver())%></td>
       <td><%=ligne.getOeufsACouver() > 0 ? eclosion : "-"%></td>
       <td><%=ligne.getPoussinsPrevus() > 0 ? origine : "-"%></td>
       <td><%=n(ligne.getPoussinsPrevus())%></td>
       <td><%=n(ligne.getVentePoussins())%></td>
       <td><%=n(ligne.getStockPoussinsFin())%></td>
       <td><%=n(ligne.getBesoinPoussins())%></td>
       <td><%=ligne.getBesoinPoussins() > 0 ? n(ligne.getEcartPoussins()) : "-"%></td>
       <td><%=n(ligne.getMortaliteTheorique() + ligne.getMortaliteReelle())%></td>
       <td><%=n(ligne.getFinVieTheorique())%></td>
       <td><%=n(ligne.getVentes())%></td>
      </tr>
     <% } %>
    </tbody>
   </table>
  </div>
 </div>
 <% } %>
 <% } %>
</div>
<script>
var pzStocksOeufs = {
<% if (resultat != null) {
   for (int si = 0; si < resultat.getJours().size(); si++) {
       LignePrevisionZootechnique sj = resultat.getJours().get(si); %>
    "<%=sj.getDateDebut()%>": <%=v(sj.getStockOeufsFin())%><%=si + 1 < resultat.getJours().size() ? "," : ""%>
<% }
} %>
};

function mettreAJourStockVente() {
    var date = document.querySelector('[name="dateVenteSimulee"]');
    var quantite = document.querySelector('[name="qteOeufsVente"]');
    var affichage = document.getElementById('pzStockOeufsDate');
    if (!date || !quantite || !affichage) return;
    var disponible = pzStocksOeufs[date.value] || 0;
    quantite.max = disponible;
    affichage.textContent = new Intl.NumberFormat('fr-FR', {
        maximumFractionDigits: 2
    }).format(disponible);
}

function afficherCalendrier() {
    var debut = document.getElementById('pzMoisDebut');
    var fin = document.getElementById('pzMoisFin');
    var mesure = document.getElementById('pzMesure');
    var table = document.getElementById('pzCalendarTable');
    if (!debut || !fin || !mesure || !table) return;

    if (debut.value > fin.value) fin.value = debut.value;
    table.querySelectorAll('.pz-calendar-month').forEach(function (cell) {
        cell.style.display = cell.dataset.month >= debut.value && cell.dataset.month <= fin.value
            ? '' : 'none';
    });
    table.querySelectorAll('[data-poussins]').forEach(function (cell) {
        var valeur = cell.dataset[mesure.value] || '0';
        var cible = cell.querySelector('a,span');
        if (cible) cible.textContent = valeur;
        else cell.textContent = valeur;
    });
    document.getElementById('pzCalendarTotalLabel').textContent =
        mesure.value === 'disponibles' || mesure.value === 'reproductrices'
            ? 'Fin du mois' : 'Total du mois';
}

function afficherZone(selecteur, visible) {
    document.querySelectorAll(selecteur).forEach(function (element) {
        element.style.display = visible ? 'block' : 'none';
        element.querySelectorAll('input,select,textarea').forEach(function (champ) {
            champ.disabled = !visible;
        });
    });
}

function zonesMode() {
    var mode = document.getElementById('mode').value;
    var lot = mode === 'LOT_REEL';
    var objectif = mode === 'OBJECTIF_POUSSINS';
    afficherZone('.simulation-zone', !lot);
    afficherZone('.lot-zone', lot);
    afficherZone('.target-zone', objectif);
    afficherZone('.effectif-zone', !lot && !objectif);
}

function preparerCalcul(form) {
    if (!form.checkValidity()) {
        form.reportValidity();
        return false;
    }
    if (form.dataset.submitted === '1') return false;
    form.dataset.submitted = '1';

    var bouton = document.getElementById('pzCalculer');
    var progression = document.getElementById('pzProgress');
    if (bouton) {
        bouton.disabled = true;
        bouton.textContent = 'Calcul en cours...';
    }
    if (progression) progression.style.display = 'inline-flex';
    return true;
}

function ouvrirSimulation() {
    var id = document.getElementById('simulationExistante').value;
    if (id) {
        location.href = '<%=h(lien)%>'
            + '?but=ferme/previsionzootechnique/previsionzootechnique-calendrier.jsp'
            + '&currentMenu=MNDNPREVZOOSIM&idSimulation=' + encodeURIComponent(id);
    }
}

zonesMode();
mettreAJourStockVente();
</script>

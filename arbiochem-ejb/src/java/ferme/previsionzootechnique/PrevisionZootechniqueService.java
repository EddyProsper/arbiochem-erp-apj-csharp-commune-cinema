package ferme.previsionzootechnique;

import avoir.CreditAvoirClient;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.time.temporal.WeekFields;
import java.text.DateFormatSymbols;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import utilitaire.UtilDB;

public class PrevisionZootechniqueService {
    private static final String SEXE_FEMELLE = "0";

    private static class Taux {
        double mortalite, ponte, oac, fertilite, eclosion;
    }

    private static class Contexte {
        String idLot, idProgramme, lotLibelle, programmeLibelle, soucheLibelle;
        LocalDate dateEclosion;
        Map<LocalDate, Double> entrees = new LinkedHashMap<LocalDate, Double>();
        Map<LocalDate, Double> mortalites = new LinkedHashMap<LocalDate, Double>();
        Map<LocalDate, Double> ventes = new LinkedHashMap<LocalDate, Double>();
        Map<LocalDate, Double> ventesPoussins = new LinkedHashMap<LocalDate, Double>();
        List<VenteSimulationZootechnique> ventesSimulees = new ArrayList<VenteSimulationZootechnique>();
    }

    private static class LotInterne {
        LocalDate date;
        String reference;
        double quantite;
        LotInterne(LocalDate date, String reference, double quantite) {
            this.date = date;
            this.reference = reference;
            this.quantite = quantite;
        }
    }

    public ResultatPrevisionZootechnique calculer(ParametresPrevisionZootechnique p) throws Exception {
        verifier(p);
        try (Connection c = new UtilDB().GetConn()) {
            return calculer(p, c);
        }
    }

    private ResultatPrevisionZootechnique calculer(ParametresPrevisionZootechnique p,
            Connection c) throws Exception {
        Contexte ctx = ParametresPrevisionZootechnique.MODE_LOT.equals(p.getMode())
                ? chargerLot(c, p.getIdLot()) : chargerSimulation(c, p);
            Map<Integer, Taux> taux = chargerTaux(c, ctx.idProgramme);
            if (taux.isEmpty())
                throw new Exception("Le programme ne contient aucune ligne femelle exploitable");
            if (ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode())) {
                LocalDate premiereEclosion = null;
                for (Map.Entry<Integer, Taux> ligne : taux.entrySet()) {
                    if (ligne.getValue().ponte > 0 && ligne.getValue().oac > 0
                            && ligne.getValue().fertilite > 0 && ligne.getValue().eclosion > 0) {
                        LocalDate date = ctx.dateEclosion.plusDays((ligne.getKey() - 1L) * 7)
                                .plusDays(p.getDelaiIncubation());
                        if (premiereEclosion == null || date.isBefore(premiereEclosion))
                            premiereEclosion = date;
                    }
                }
                if (premiereEclosion == null || premiereEclosion.isAfter(p.getDateFin().toLocalDate()))
                    throw new Exception("Aucune éclosion possible pendant la planification");
                long bas = 0, haut = 1;
                ResultatPrevisionZootechnique resultat;
                while (true) {
                    ctx.entrees.put(ctx.dateEclosion, (double) haut);
                    resultat = calculerCalendrier(p, ctx, taux);
                    if (couvreBesoins(resultat, premiereEclosion)) break;
                    if (haut >= 1000000000L)
                        throw new Exception("Objectif impossible à atteindre avec ce programme et ces dates");
                    haut *= 2;
                }
                while (haut - bas > 1) {
                    long milieu = bas + (haut - bas) / 2;
                    ctx.entrees.put(ctx.dateEclosion, (double) milieu);
                    ResultatPrevisionZootechnique essai = calculerCalendrier(p, ctx, taux);
                    if (couvreBesoins(essai, premiereEclosion)) {
                        haut = milieu;
                        resultat = essai;
                    } else bas = milieu;
                }
                ctx.entrees.put(ctx.dateEclosion, (double) haut);
                resultat = calculerCalendrier(p, ctx, taux);
                if (p.getDateDebut().toLocalDate().isBefore(premiereEclosion))
                    resultat.getAvertissements().add("Les échéances avant le " + premiereEclosion
                            + " sont impossibles : aucun poussin n'a encore éclos.");
                return resultat;
            }
        return calculerCalendrier(p, ctx, taux);
    }

    private boolean couvreBesoins(ResultatPrevisionZootechnique resultat,
            LocalDate premiereEclosion) {
        for (LignePrevisionZootechnique jour : resultat.getJours())
            if (jour.getBesoinPoussins() > 0
                    && !jour.getDateDebut().toLocalDate().isBefore(premiereEclosion)
                    && jour.getEcartPoussins() < -0.000001)
                return false;
        return true;
    }

    public List<String[]> listerLots() throws Exception {
        Connection c = new UtilDB().GetConn();
        try {
            String sql = "select l.id,l.nomlot,nvl(p.code,p.id),nvl(s.val,l.idsouche) "
                    + "from lot l left join programmezootechnique p on p.id=l.idprogramme "
                    + "left join souche s on s.id=l.idsouche where l.etat=11 and l.idprogramme is not null order by l.nomlot";
            return lireChoix(c, sql);
        } finally {
            c.close();
        }
    }

    public List<String[]> listerProgrammes() throws Exception {
        Connection c = new UtilDB().GetConn();
        try {
            String sql = "select p.id,p.code||' - '||p.version,p.id,nvl(s.val,p.idsouche) "
                    + "from programmezootechnique p left join souche s on s.id=p.idsouche order by p.code,p.version";
            return lireChoix(c, sql);
        } finally {
            c.close();
        }
    }

    public List<String[]> listerSimulations() throws Exception {
        try (Connection c = new UtilDB().GetConn()) {
            return lireChoix(c, "select s.id,s.libelle,s.modecalcul,nvl(p.code,p.id) "
                + "from simulationzootechnique s join programmezootechnique p on p.id=s.idprogramme "
                + "where s.etat=1 order by s.id desc");
        }
    }

    public List<String[]> listerClients() throws Exception {
        try (Connection c = new UtilDB().GetConn()) {
            return lireChoix(c, "select id,nvl(nom,id),to_char(nvl(pourcentageavoir,100)),'Client' "
                    + "from client order by nom,id");
        }
    }

    public List<VenteSimulationZootechnique> listerVentesSimulees(String idSimulation)
            throws Exception {
        try (Connection c = new UtilDB().GetConn()) {
            List<VenteSimulationZootechnique> ventes = chargerVentesSimulees(c, idSimulation);
            for (VenteSimulationZootechnique vente : ventes) chargerPrelevements(c, vente);
            return ventes;
        }
    }

    public String ajouterVenteSimulee(String idSimulation, Date dateVente,
            String idClient, double qtePoulets, double qteOeufs,
            BigDecimal prixPoulet, BigDecimal prixOeuf, String remarque) throws Exception {
        ParametresPrevisionZootechnique p = chargerSimulation(idSimulation);
        if (dateVente == null || dateVente.before(p.getDateDebut()) || dateVente.after(p.getDateFin()))
            throw new Exception("La date de vente doit etre dans la simulation");
        if (vide(idClient)) throw new Exception("Le client est obligatoire");
        if (!Double.isFinite(qtePoulets) || !Double.isFinite(qteOeufs)
                || qtePoulets < 0 || qteOeufs < 0 || qtePoulets + qteOeufs <= 0)
            throw new Exception("Saisissez au moins une quantite positive");
        prixPoulet = argent(prixPoulet);
        prixOeuf = argent(prixOeuf);
        if (prixPoulet.signum() < 0 || prixOeuf.signum() < 0)
            throw new Exception("Les prix ne peuvent pas etre negatifs");

        try (Connection c = new UtilDB().GetConn()) {
            c.setAutoCommit(false);
            try {
                try (PreparedStatement ps = c.prepareStatement(
                        "select max(datevente) from simulationzootechniquevente where idsimulation=?")) {
                    ps.setString(1, idSimulation);
                    try (ResultSet rs = ps.executeQuery()) {
                        rs.next();
                        Date derniere = rs.getDate(1);
                        if (derniere != null && dateVente.before(derniere))
                            throw new Exception("Ajoutez les ventes simulees dans l'ordre chronologique");
                    }
                }
                BigDecimal pourcentage;
                try (PreparedStatement ps = c.prepareStatement(
                        "select nvl(pourcentageavoir,100) from client where id=?")) {
                    ps.setString(1, idClient);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new Exception("Client introuvable");
                        pourcentage = rs.getBigDecimal(1);
                    }
                }
                if (pourcentage.signum() < 0 || pourcentage.compareTo(new BigDecimal("100")) > 0)
                    throw new Exception("Le pourcentage d'avoir doit etre entre 0 et 100");
                String id;
                try (PreparedStatement ps = c.prepareStatement(
                        "select 'SIMV'||lpad(seq_simulationzoovente.nextval,7,'0') from dual");
                     ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    id = rs.getString(1);
                }
                BigDecimal total = argent(prixPoulet.multiply(BigDecimal.valueOf(qtePoulets))
                        .add(prixOeuf.multiply(BigDecimal.valueOf(qteOeufs))));
                try (PreparedStatement ps = c.prepareStatement(
                        "insert into simulationzootechniquevente(id,idsimulation,datevente,idclient,"
                      + "qtepoulets,qteoeufs,prixpoulet,prixoeuf,montanttotal,montantavoir,"
                      + "pouletsavant,pouletsapres,oeufsavant,oeufsapres,remarque) "
                      + "values(?,?,?,?,?,?,?,?,?,0,0,0,0,0,?)")) {
                    ps.setString(1, id);
                    ps.setString(2, idSimulation);
                    ps.setDate(3, dateVente);
                    ps.setString(4, idClient);
                    ps.setDouble(5, qtePoulets);
                    ps.setDouble(6, qteOeufs);
                    ps.setBigDecimal(7, prixPoulet);
                    ps.setBigDecimal(8, prixOeuf);
                    ps.setBigDecimal(9, total);
                    ps.setString(10, remarque);
                    ps.executeUpdate();
                }

                ResultatPrevisionZootechnique resultatCalcule = calculer(p, c);
                VenteSimulationZootechnique vente = null;
                for (VenteSimulationZootechnique v : chargerVentesSimulees(c, idSimulation))
                    if (id.equals(v.getId())) { vente = v; break; }
                // Recalculer avec les objets dont les prelevements sont alimentes par le moteur.
                Contexte contexte = chargerSimulation(c, p);
                if (ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode()))
                    contexte.entrees.put(contexte.dateEclosion,
                            resultatCalcule.getEffectifInitialNecessaire());
                Map<Integer, Taux> taux = chargerTaux(c, contexte.idProgramme);
                calculerCalendrier(p, contexte, taux);
                for (VenteSimulationZootechnique v : contexte.ventesSimulees)
                    if (id.equals(v.getId())) { vente = v; break; }
                if (vente == null) throw new Exception("Vente simulee introuvable apres calcul");
                double prisPoulets = sommePrelevee(vente, VenteSimulationZootechnique.LOT_REPRODUCTRICE)
                        + sommePrelevee(vente, VenteSimulationZootechnique.LOT_POUSSIN);
                double prisOeufs = sommePrelevee(vente, VenteSimulationZootechnique.LOT_OEUF);
                if (prisPoulets + 0.000001 < qtePoulets)
                    throw new Exception("Stock de poulets insuffisant a cette date (disponible : "
                            + Math.round(vente.getPouletsAvant()) + ")");
                if (prisOeufs + 0.000001 < qteOeufs)
                    throw new Exception("Stock d'oeufs insuffisant a cette date (disponible : "
                            + Math.round(vente.getOeufsAvant()) + ")");

                BigDecimal plafond = argent(total.multiply(pourcentage)
                        .divide(new BigDecimal("100"), 2, RoundingMode.HALF_UP));
                BigDecimal restePlafond = plafond;
                for (CreditAvoirClient.Solde avoir : CreditAvoirClient.disponibles(c, idClient)) {
                    BigDecimal deja = avoirSimuleDeja(c, idSimulation, avoir.id);
                    BigDecimal disponible = avoir.disponible.subtract(deja).max(BigDecimal.ZERO);
                    BigDecimal pris = disponible.min(restePlafond);
                    if (pris.signum() > 0) {
                        vente.getPrelevements().add(new VenteSimulationZootechnique.Prelevement(
                                VenteSimulationZootechnique.LOT_AVOIR, avoir.id, null, 0, pris));
                        restePlafond = restePlafond.subtract(pris);
                    }
                    if (restePlafond.signum() <= 0) break;
                }
                vente.setMontantAvoir(plafond.subtract(restePlafond));
                enregistrerPrelevements(c, vente);
                try (PreparedStatement ps = c.prepareStatement(
                        "update simulationzootechniquevente set montantavoir=?,pouletsavant=?,"
                      + "pouletsapres=?,oeufsavant=?,oeufsapres=? where id=?")) {
                    ps.setBigDecimal(1, vente.getMontantAvoir());
                    ps.setDouble(2, vente.getPouletsAvant());
                    ps.setDouble(3, vente.getPouletsApres());
                    ps.setDouble(4, vente.getOeufsAvant());
                    ps.setDouble(5, vente.getOeufsApres());
                    ps.setString(6, id);
                    ps.executeUpdate();
                }
                c.commit();
                return id;
            } catch (Exception e) {
                c.rollback();
                throw e;
            }
        }
    }

    public void supprimerVenteSimulee(String idSimulation, String idVente) throws Exception {
        try (Connection c = new UtilDB().GetConn();
             PreparedStatement ps = c.prepareStatement(
                "delete from simulationzootechniquevente v where v.id=? and v.idsimulation=? "
              + "and not exists (select 1 from simulationzootechniquevente x "
              + "where x.idsimulation=v.idsimulation and (x.datevente>v.datevente "
              + "or (x.datevente=v.datevente and x.id>v.id)))")) {
            ps.setString(1, idVente);
            ps.setString(2, idSimulation);
            if (ps.executeUpdate() != 1)
                throw new Exception("Supprimez d'abord la vente simulee la plus recente");
        }
    }

    public String enregistrerSimulation(ParametresPrevisionZootechnique p) throws Exception {
        verifier(p);
        if (ParametresPrevisionZootechnique.MODE_LOT.equals(p.getMode()))
            throw new Exception("Un lot réel ne se sauvegarde pas comme simulation");
        try (Connection c = new UtilDB().GetConn()) {
            boolean proprietaire = c.getAutoCommit();
            if (proprietaire) c.setAutoCommit(false);
            try {
                String id = p.getIdSimulation();
                if (vide(id)) {
                    try (PreparedStatement ps = c.prepareStatement("select 'SIMZ'||lpad(seq_simulationzoo.nextval,6,'0') from dual");
                         ResultSet rs = ps.executeQuery()) {
                        rs.next();
                        id = rs.getString(1);
                    }
                    try (PreparedStatement ps = c.prepareStatement(
                            "insert into simulationzootechnique(id,libelle,idprogramme,idsouche,modecalcul,"
                          + "datedebut,datefin,dateeclosion,datemiseenparquet,effectifinitial,effectiffemelle,"
                          + "effectifmale,besoinpoussins,typefrequence,intervallefrequence,delaiincubation,"
                          + "dureeviesemaines,etat) values(?,?,?,(select idsouche from programmezootechnique "
                          + "where id=?),?,?,?,?,?,?,?,?,?,?,?,?,?,1)")) {
                        renseignerSimulation(ps, id, p);
                        ps.executeUpdate();
                    }
                } else {
                    try (PreparedStatement ps = c.prepareStatement(
                            "update simulationzootechnique set libelle=?,idprogramme=?,"
                          + "idsouche=(select idsouche from programmezootechnique where id=?),modecalcul=?,"
                          + "datedebut=?,datefin=?,dateeclosion=?,datemiseenparquet=?,effectifinitial=?,"
                          + "effectiffemelle=?,effectifmale=?,besoinpoussins=?,typefrequence=?,"
                          + "intervallefrequence=?,delaiincubation=?,dureeviesemaines=? where id=? and etat=1")) {
                        ps.setString(1, p.getLibelle());
                        ps.setString(2, p.getIdProgramme());
                        ps.setString(3, p.getIdProgramme());
                        ps.setString(4, p.getMode());
                        ps.setDate(5, p.getDateDebut());
                        ps.setDate(6, p.getDateFin());
                        ps.setDate(7, p.getDateEclosion());
                        ps.setDate(8, p.getDateMiseEnParquet());
                        ps.setDouble(9, p.getEffectifSimulation());
                        ps.setDouble(10, p.getEffectifSimulation());
                        ps.setInt(11, p.getEffectifMale());
                        ps.setDouble(12, p.getBesoinPoussins());
                        ps.setString(13, p.getFrequence());
                        ps.setInt(14, p.getIntervalleFrequence());
                        ps.setInt(15, p.getDelaiIncubation());
                        ps.setInt(16, p.getDureeVieSemaines());
                        ps.setString(17, id);
                        if (ps.executeUpdate() != 1) throw new Exception("Simulation introuvable");
                    }
                }
                if (proprietaire) c.commit();
                return id;
            } catch (Exception e) {
                if (proprietaire) c.rollback();
                throw e;
            }
        }
    }

    private void renseignerSimulation(PreparedStatement ps, String id,
            ParametresPrevisionZootechnique p) throws Exception {
        ps.setString(1, id);
        ps.setString(2, p.getLibelle());
        ps.setString(3, p.getIdProgramme());
        ps.setString(4, p.getIdProgramme());
        ps.setString(5, p.getMode());
        ps.setDate(6, p.getDateDebut());
        ps.setDate(7, p.getDateFin());
        ps.setDate(8, p.getDateEclosion());
        ps.setDate(9, p.getDateMiseEnParquet());
        ps.setDouble(10, p.getEffectifSimulation());
        ps.setDouble(11, p.getEffectifSimulation());
        ps.setInt(12, p.getEffectifMale());
        ps.setDouble(13, p.getBesoinPoussins());
        ps.setString(14, p.getFrequence());
        ps.setInt(15, p.getIntervalleFrequence());
        ps.setInt(16, p.getDelaiIncubation());
        ps.setInt(17, p.getDureeVieSemaines());
    }

    public ParametresPrevisionZootechnique chargerSimulation(String id) throws Exception {
        if (vide(id)) throw new Exception("Identifiant de simulation absent");
        try (Connection c = new UtilDB().GetConn();
             PreparedStatement ps = c.prepareStatement(
                "select id,libelle,idprogramme,modecalcul,datedebut,datefin,dateeclosion,"
              + "datemiseenparquet,nvl(effectiffemelle,effectifinitial),nvl(effectifmale,0),"
              + "besoinpoussins,typefrequence,intervallefrequence,delaiincubation,"
              + "nvl(dureeviesemaines,72) "
              + "from simulationzootechnique where id=? and etat=1")) {
            ps.setString(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new Exception("Simulation introuvable : " + id);
                ParametresPrevisionZootechnique p = new ParametresPrevisionZootechnique();
                p.setIdSimulation(rs.getString(1));
                p.setLibelle(rs.getString(2));
                p.setIdProgramme(rs.getString(3));
                p.setMode(rs.getString(4));
                p.setDateDebut(rs.getDate(5));
                p.setDateReference(p.getDateDebut());
                p.setDateFin(rs.getDate(6));
                p.setDateEclosion(rs.getDate(7));
                p.setDateMiseEnParquet(rs.getDate(8));
                p.setEffectifSimulation(rs.getDouble(9));
                p.setEffectifMale(rs.getInt(10));
                p.setBesoinPoussins(rs.getDouble(11));
                p.setFrequence(rs.getString(12));
                p.setIntervalleFrequence(rs.getInt(13));
                p.setDelaiIncubation(rs.getInt(14));
                p.setDureeVieSemaines(rs.getInt(15));
                p.setAnnee(p.getDateDebut().toLocalDate().getYear());
                return p;
            }
        }
    }

    public List<EvenementSimulationZootechnique> listerEvenements(String id) throws Exception {
        List<EvenementSimulationZootechnique> liste = new ArrayList<EvenementSimulationZootechnique>();
        try (Connection c = new UtilDB().GetConn();
             PreparedStatement ps = c.prepareStatement(
                "select id,idsimulation,daty,typeevenement,qte,remarque "
              + "from simulationzootechniqueevenement where idsimulation=? order by daty,id")) {
            ps.setString(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    EvenementSimulationZootechnique e = new EvenementSimulationZootechnique();
                    e.setId(rs.getString(1));
                    e.setIdSimulation(rs.getString(2));
                    e.setDaty(rs.getDate(3));
                    e.setTypeEvenement(rs.getString(4));
                    e.setQte(rs.getDouble(5));
                    e.setRemarque(rs.getString(6));
                    liste.add(e);
                }
            }
        }
        return liste;
    }

    public void ajouterEvenement(String id, Date date, String type, double qte,
            String remarque) throws Exception {
        ParametresPrevisionZootechnique p = chargerSimulation(id);
        if (date == null || date.before(p.getDateDebut()) || date.after(p.getDateFin()))
            throw new Exception("La date de l'événement doit être dans la simulation");
        if (!Double.isFinite(qte) || qte <= 0)
            throw new Exception("La quantité doit être positive");
        if (!EvenementSimulationZootechnique.MORTALITE.equals(type)
                && !EvenementSimulationZootechnique.VENTE_REPRODUCTRICE.equals(type)
                && !EvenementSimulationZootechnique.ENTREE_REPRODUCTRICE.equals(type)
                && !EvenementSimulationZootechnique.VENTE_POUSSIN.equals(type))
            throw new Exception("Type d'événement invalide");
        try (Connection c = new UtilDB().GetConn();
             PreparedStatement ps = c.prepareStatement(
                "insert into simulationzootechniqueevenement(id,idsimulation,daty,typeevenement,qte,remarque) "
              + "values('SIME'||lpad(seq_simulationzooevt.nextval,7,'0'),?,?,?,?,?)")) {
            ps.setString(1, id);
            ps.setDate(2, date);
            ps.setString(3, type);
            ps.setDouble(4, qte);
            ps.setString(5, remarque);
            ps.executeUpdate();
        }
    }

    public void supprimerEvenement(String id, String idEvenement) throws Exception {
        try (Connection c = new UtilDB().GetConn();
             PreparedStatement ps = c.prepareStatement(
                "delete from simulationzootechniqueevenement where id=? and idsimulation=?")) {
            ps.setString(1, idEvenement);
            ps.setString(2, id);
            if (ps.executeUpdate() != 1) throw new Exception("Événement introuvable");
        }
    }

    private List<VenteSimulationZootechnique> chargerVentesSimulees(Connection c,
            String idSimulation) throws Exception {
        List<VenteSimulationZootechnique> ventes = new ArrayList<VenteSimulationZootechnique>();
        try (PreparedStatement ps = c.prepareStatement(
                "select v.id,v.idsimulation,v.datevente,v.idclient,nvl(cl.nom,v.idclient),"
              + "v.qtepoulets,v.qteoeufs,v.prixpoulet,v.prixoeuf,v.montanttotal,v.montantavoir,"
              + "v.pouletsavant,v.pouletsapres,v.oeufsavant,v.oeufsapres,v.remarque "
              + "from simulationzootechniquevente v left join client cl on cl.id=v.idclient "
              + "where v.idsimulation=? order by v.datevente,v.id")) {
            ps.setString(1, idSimulation);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    VenteSimulationZootechnique v = new VenteSimulationZootechnique();
                    v.setId(rs.getString(1));
                    v.setIdSimulation(rs.getString(2));
                    v.setDateVente(rs.getDate(3));
                    v.setIdClient(rs.getString(4));
                    v.setClientLibelle(rs.getString(5));
                    v.setQtePoulets(rs.getDouble(6));
                    v.setQteOeufs(rs.getDouble(7));
                    v.setPrixPoulet(rs.getBigDecimal(8));
                    v.setPrixOeuf(rs.getBigDecimal(9));
                    v.setMontantTotal(rs.getBigDecimal(10));
                    v.setMontantAvoir(rs.getBigDecimal(11));
                    v.setPouletsAvant(rs.getDouble(12));
                    v.setPouletsApres(rs.getDouble(13));
                    v.setOeufsAvant(rs.getDouble(14));
                    v.setOeufsApres(rs.getDouble(15));
                    v.setRemarque(rs.getString(16));
                    ventes.add(v);
                }
            }
        }
        return ventes;
    }

    private void chargerPrelevements(Connection c, VenteSimulationZootechnique vente)
            throws Exception {
        try (PreparedStatement ps = c.prepareStatement(
                "select typestock,referencelot,datelot,quantite,montant "
              + "from simulationzootechniqueventelot where idvente=? order by ordre,id")) {
            ps.setString(1, vente.getId());
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next())
                    vente.getPrelevements().add(new VenteSimulationZootechnique.Prelevement(
                            rs.getString(1), rs.getString(2), rs.getDate(3),
                            rs.getDouble(4), rs.getBigDecimal(5)));
            }
        }
    }

    private void enregistrerPrelevements(Connection c, VenteSimulationZootechnique vente)
            throws Exception {
        try (PreparedStatement del = c.prepareStatement(
                "delete from simulationzootechniqueventelot where idvente=?")) {
            del.setString(1, vente.getId());
            del.executeUpdate();
        }
        int ordre = 0;
        for (VenteSimulationZootechnique.Prelevement lot : vente.getPrelevements()) {
            try (PreparedStatement ps = c.prepareStatement(
                    "insert into simulationzootechniqueventelot(id,idvente,typestock,referencelot,"
                  + "datelot,quantite,montant,ordre) values(" 
                  + "'SIMVL'||lpad(seq_simulationzooventelot.nextval,8,'0'),?,?,?,?,?,?,?)")) {
                ps.setString(1, vente.getId());
                ps.setString(2, lot.getTypeStock());
                ps.setString(3, lot.getReferenceLot());
                ps.setDate(4, lot.getDateLot());
                ps.setDouble(5, lot.getQuantite());
                ps.setBigDecimal(6, lot.getMontant());
                ps.setInt(7, ++ordre);
                ps.executeUpdate();
            }
        }
    }

    private BigDecimal avoirSimuleDeja(Connection c, String idSimulation, String idAvoir)
            throws Exception {
        try (PreparedStatement ps = c.prepareStatement(
                "select nvl(sum(l.montant),0) from simulationzootechniqueventelot l "
              + "join simulationzootechniquevente v on v.id=l.idvente "
              + "where v.idsimulation=? and l.typestock=? and l.referencelot=?")) {
            ps.setString(1, idSimulation);
            ps.setString(2, VenteSimulationZootechnique.LOT_AVOIR);
            ps.setString(3, idAvoir);
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                return argent(rs.getBigDecimal(1));
            }
        }
    }

    private double sommePrelevee(VenteSimulationZootechnique vente, String type) {
        double total = 0;
        for (VenteSimulationZootechnique.Prelevement p : vente.getPrelevements())
            if (type.equals(p.getTypeStock())) total += p.getQuantite();
        return total;
    }

    private BigDecimal argent(BigDecimal valeur) {
        return (valeur == null ? BigDecimal.ZERO : valeur).setScale(2, RoundingMode.HALF_UP);
    }

    private List<String[]> lireChoix(Connection c, String sql) throws Exception {
        List<String[]> r = new ArrayList<String[]>();
        PreparedStatement ps = c.prepareStatement(sql);
        ResultSet rs = ps.executeQuery();
        try {
            while (rs.next())
                r.add(new String[] { rs.getString(1), rs.getString(2), rs.getString(3), rs.getString(4) });
        } finally {
            rs.close();
            ps.close();
        }
        return r;
    }

    private void verifier(ParametresPrevisionZootechnique p) throws Exception {
        if (p.getAnnee() < 2000 || p.getAnnee() > 2100)
            throw new Exception("L'année doit être comprise entre 2000 et 2100");
        if (!ParametresPrevisionZootechnique.FREQUENCE_JOUR.equals(p.getFrequence())
                && !ParametresPrevisionZootechnique.FREQUENCE_SEMAINE.equals(p.getFrequence())
                && !ParametresPrevisionZootechnique.FREQUENCE_MOIS.equals(p.getFrequence()))
            throw new Exception("Fréquence invalide");
        if (p.getIntervalleFrequence() < 1 || p.getDelaiIncubation() < 1
                || p.getDelaiIncubation() > 100 || p.getDureeVieSemaines() < 1
                || p.getDureeVieSemaines() > 1000)
            throw new Exception("Intervalle, incubation ou durée de vie invalide");
        if (p.getEffectifMale() < 0)
            throw new Exception("L'effectif mâle ne peut pas être négatif");
        if (ParametresPrevisionZootechnique.MODE_LOT.equals(p.getMode())) {
            if (vide(p.getIdLot()))
                throw new Exception("Le lot est obligatoire");
        } else if (ParametresPrevisionZootechnique.MODE_SIMULATION.equals(p.getMode())
                || ParametresPrevisionZootechnique.MODE_EFFECTIF.equals(p.getMode())
                || ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode())) {
            if (vide(p.getIdProgramme()))
                throw new Exception("Le programme est obligatoire en simulation");
            if (p.getDateEclosion() == null || p.getDateDebut() == null || p.getDateFin() == null)
                throw new Exception("Les dates d'éclosion, de début et de fin sont obligatoires");
            if (p.getDateFin().before(p.getDateDebut())
                    || p.getDateFin().before(p.getDateEclosion()))
                throw new Exception("Chronologie des dates invalide");
            if (p.getDateMiseEnParquet() != null
                    && p.getDateMiseEnParquet().before(p.getDateEclosion()))
                throw new Exception("La mise en parquet ne peut pas précéder la naissance");
            if (ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode())) {
                if (p.getBesoinPoussins() <= 0)
                    throw new Exception("L'objectif de poussins doit être positif");
            } else if (p.getEffectifSimulation() <= 0)
                throw new Exception("L'effectif initial doit être positif");
        } else
            throw new Exception("Mode de prévision invalide");
    }

    private Contexte chargerLot(Connection c, String idLot) throws Exception {
        Contexte x = new Contexte();
        String sql = "select l.id,l.nomlot,l.dateeclosion,l.idprogramme,p.code||' - '||p.version,nvl(s.val,l.idsouche) "
                + "from lot l join programmezootechnique p on p.id=l.idprogramme left join souche s on s.id=l.idsouche "
                + "where l.id=? and l.etat=11";
        PreparedStatement ps = c.prepareStatement(sql);
        ps.setString(1, idLot);
        ResultSet rs = ps.executeQuery();
        try {
            if (!rs.next())
                throw new Exception("Lot validé avec programme introuvable");
            x.idLot = rs.getString(1);
            x.lotLibelle = rs.getString(2);
            x.dateEclosion = rs.getDate(3).toLocalDate();
            x.idProgramme = rs.getString(4);
            x.programmeLibelle = rs.getString(5);
            x.soucheLibelle = rs.getString(6);
        } finally {
            rs.close();
            ps.close();
        }
        chargerEntreesFemelles(c, x);
        chargerEvenements(c,
                "select s.daty,sum(nvl(d.mortalite,0)) from suivijournalier s join suivijournalierdetail d on d.idmere=s.id where s.idlot=? group by s.daty",
                x.idLot, x.mortalites);
        chargerEvenements(c, "select daty,sum(qte) from ventereproductrice where idlot=? and etat=11 group by daty",
                x.idLot, x.ventes);
        return x;
    }

    private void chargerEntreesFemelles(Connection c, Contexte x) throws Exception {
        String sql = "select t.daty,sum(d.qte) from triagebatimentparquet t join triagebatimentparquetdetail d on d.idmere=t.id "
                + "where t.idlot=? and t.etat=11 and d.idsexe=? and not exists (select 1 from triagebatimentparquet t2 "
                + "where t2.idlot=t.idlot and t2.idplacement=t.idplacement and t2.etat=11 "
                + "and (t2.daty>t.daty or (t2.daty=t.daty and t2.id>t.id))) group by t.daty order by t.daty";
        PreparedStatement ps = c.prepareStatement(sql);
        ps.setString(1, x.idLot);
        ps.setString(2, SEXE_FEMELLE);
        ResultSet rs = ps.executeQuery();
        try {
            while (rs.next())
                x.entrees.put(rs.getDate(1).toLocalDate(), rs.getDouble(2));
        } finally {
            rs.close();
            ps.close();
        }
        if (x.entrees.isEmpty())
            throw new Exception("Ce lot ne possède aucun effectif femelle issu d'un triage validé");
    }

    private Contexte chargerSimulation(Connection c, ParametresPrevisionZootechnique p) throws Exception {
        Contexte x = new Contexte();
        x.idProgramme = p.getIdProgramme();
        x.dateEclosion = p.getDateEclosion().toLocalDate();
        x.lotLibelle = "Simulation théorique";
        PreparedStatement ps = c.prepareStatement(
                "select p.code||' - '||p.version,nvl(s.val,p.idsouche) from programmezootechnique p left join souche s on s.id=p.idsouche where p.id=?");
        ps.setString(1, x.idProgramme);
        ResultSet rs = ps.executeQuery();
        try {
            if (!rs.next())
                throw new Exception("Programme introuvable");
            x.programmeLibelle = rs.getString(1);
            x.soucheLibelle = rs.getString(2);
        } finally {
            rs.close();
            ps.close();
        }
        // Rejouer la ponte avant le calendrier : les œufs déjà incubés
        // éclosent même si une reproductrice meurt ensuite.
        x.entrees.put(x.dateEclosion, ParametresPrevisionZootechnique.MODE_OBJECTIF.equals(p.getMode())
                ? 1.0 : p.getEffectifSimulation());
        if (!vide(p.getIdSimulation())) {
            x.ventesSimulees.addAll(chargerVentesSimulees(c, p.getIdSimulation()));
            try (PreparedStatement events = c.prepareStatement(
                    "select daty,typeevenement,sum(qte) from simulationzootechniqueevenement "
                  + "where idsimulation=? group by daty,typeevenement order by daty")) {
                events.setString(1, p.getIdSimulation());
                try (ResultSet lignes = events.executeQuery()) {
                    while (lignes.next()) {
                        LocalDate jour = lignes.getDate(1).toLocalDate();
                        String type = lignes.getString(2);
                        Map<LocalDate, Double> cible = EvenementSimulationZootechnique.MORTALITE.equals(type)
                                ? x.mortalites : EvenementSimulationZootechnique.VENTE_REPRODUCTRICE.equals(type)
                                ? x.ventes : EvenementSimulationZootechnique.VENTE_POUSSIN.equals(type)
                                ? x.ventesPoussins : x.entrees;
                        Double ancien = cible.get(jour);
                        cible.put(jour, (ancien == null ? 0 : ancien) + lignes.getDouble(3));
                    }
                }
            }
        }
        return x;
    }

    private void chargerEvenements(Connection c, String sql, String id, Map<LocalDate, Double> cible) throws Exception {
        PreparedStatement ps = c.prepareStatement(sql);
        ps.setString(1, id);
        ResultSet rs = ps.executeQuery();
        try {
            while (rs.next())
                cible.put(rs.getDate(1).toLocalDate(), rs.getDouble(2));
        } finally {
            rs.close();
            ps.close();
        }
    }

    private Map<Integer, Taux> chargerTaux(Connection c, String idProgramme) throws Exception {
        Map<Integer, Taux> r = new LinkedHashMap<Integer, Taux>();
        PreparedStatement ps = c.prepareStatement(
                "select age,mortalite,pontehebdomadaire,oacpourcentage,fertilite,tauxeclosion from programmezootechniquedetails where idmere=? and idsexe=?");
        ps.setString(1, idProgramme);
        ps.setString(2, SEXE_FEMELLE);
        ResultSet rs = ps.executeQuery();
        try {
            while (rs.next()) {
                try {
                    int age = (int) Math.floor(Double.parseDouble(rs.getString(1).trim().replace(',', '.')));
                    Taux t = new Taux();
                    t.mortalite = rs.getDouble(2);
                    t.ponte = rs.getDouble(3);
                    t.oac = rs.getDouble(4);
                    t.fertilite = rs.getDouble(5);
                    t.eclosion = rs.getDouble(6);
                    r.put(age, t);
                } catch (Exception ignore) {
                }
            }
        } finally {
            rs.close();
            ps.close();
        }
        return r;
    }

    private ResultatPrevisionZootechnique calculerCalendrier(ParametresPrevisionZootechnique p, Contexte x,
            Map<Integer, Taux> taux) {
        ResultatPrevisionZootechnique r = new ResultatPrevisionZootechnique();
        r.setMode(p.getMode());
        r.setLotLibelle(x.lotLibelle);
        r.setProgrammeLibelle(x.programmeLibelle);
        r.setSoucheLibelle(x.soucheLibelle);
        r.setFrequence(p.getFrequence());
        LocalDate debutAnnee = LocalDate.of(p.getAnnee(), 1, 1);
        LocalDate finAnnee = ParametresPrevisionZootechnique.MODE_LOT.equals(p.getMode())
                ? LocalDate.of(p.getAnnee(), 12, 31) : p.getDateFin().toLocalDate();
        LocalDate debutCalcul = debutAnnee;
        for (LocalDate d : x.entrees.keySet())
            if (d.isBefore(debutCalcul))
                debutCalcul = d;
        Map<String, LignePrevisionZootechnique> mois = new LinkedHashMap<String, LignePrevisionZootechnique>();
        Map<String, LignePrevisionZootechnique> details = new LinkedHashMap<String, LignePrevisionZootechnique>();
        Set<Integer> agesManquants = new LinkedHashSet<Integer>();
        double effectif = 0;
        double stockPoussins = 0;
        List<LotInterne> lotsPoussins = new ArrayList<LotInterne>();
        List<LotInterne> lotsOeufs = new ArrayList<LotInterne>();
        Map<LocalDate, Double> incubations = new LinkedHashMap<LocalDate, Double>();
        for (VenteSimulationZootechnique venteSimulee : x.ventesSimulees)
            venteSimulee.getPrelevements().clear();
        r.setEffectifInitialNecessaire(valeur(x.entrees, x.dateEclosion));
        DateFormatSymbols dfs = new DateFormatSymbols(Locale.FRENCH);
        long dureeVieJours = p.getDureeVieSemaines() * 7L;
        for (LocalDate d = debutCalcul; !d.isAfter(finAnnee); d = d.plusDays(1)) {
            double debut = effectif, entree = valeur(x.entrees, d), base = debut + entree;
            long ageJours = ChronoUnit.DAYS.between(x.dateEclosion, d);
            int age = ageJours < 0 ? 0 : (int) Math.floor(ageJours / 7.0) + 1;
            Taux t = age > 0 ? taux.get(age) : null;
            double finVieTheorique = ageJours >= dureeVieJours ? base : 0;
            double disponible = Math.max(0, base - finVieTheorique);
            double mortReelle = Math.min(disponible, valeur(x.mortalites, d));
            double vente = Math.min(Math.max(0, disponible - mortReelle), valeur(x.ventes, d));
            boolean actif = disponible > 0, couvert = actif && t != null;
            double mortTheo = (couvert && mortReelle == 0)
                    ? Math.min(disponible - mortReelle - vente,
                            disponible * t.mortalite / 700.0)
                    : 0;
            double fin = Math.max(0, disponible - mortReelle - vente - mortTheo);
            double oeufs = couvert ? fin * Math.max(0, t.ponte) / 700.0 : 0;
            double oacPrevu = oeufs * (couvert ? pourcentage(t.oac) : 0);
            if (oeufs > 0)
                lotsOeufs.add(new LotInterne(d, "OEUF-" + d, oeufs));
            // Une vente ne peut utiliser que le stock reellement libre apres
            // la mise en incubation planifiee du jour.
            double oac = retirerLots(lotsOeufs, oacPrevu, false, null,
                    VenteSimulationZootechnique.LOT_OEUF);
            double fertiles = oac * (couvert ? pourcentage(t.fertilite) : 0);
            double eclosion = fertiles * (couvert ? pourcentage(t.eclosion) : 0);
            LocalDate dateEclosionPoussins = d.plusDays(p.getDelaiIncubation());
            Double enAttente = incubations.get(dateEclosionPoussins);
            incubations.put(dateEclosionPoussins,
                    (enAttente == null ? 0 : enAttente) + eclosion);
            double poussins = valeur(incubations, d);
            if (poussins > 0)
                lotsPoussins.add(new LotInterne(d, "POUSSIN-" + d, poussins));
            double ventePoussins = retirerLots(lotsPoussins, valeur(x.ventesPoussins, d),
                    false, null, VenteSimulationZootechnique.LOT_POUSSIN);
            double ventePouletsSimulee = 0;
            double venteOeufsSimulee = 0;
            for (VenteSimulationZootechnique venteSimulee : x.ventesSimulees) {
                if (!d.equals(venteSimulee.getDateVente().toLocalDate())) continue;
                double pouletsAvant = fin + totalLots(lotsPoussins);
                double oeufsAvant = totalLots(lotsOeufs);
                venteSimulee.setPouletsAvant(pouletsAvant);
                venteSimulee.setOeufsAvant(oeufsAvant);
                double restePoulets = venteSimulee.getQtePoulets();
                double reproductrices = Math.min(fin, restePoulets);
                if (reproductrices > 0) {
                    fin -= reproductrices;
                    restePoulets -= reproductrices;
                    venteSimulee.getPrelevements().add(
                            new VenteSimulationZootechnique.Prelevement(
                                VenteSimulationZootechnique.LOT_REPRODUCTRICE,
                                "REPRODUCTRICES-INITIALES", Date.valueOf(x.dateEclosion),
                                reproductrices, BigDecimal.ZERO));
                }
                double poussinsVendus = retirerLots(lotsPoussins, restePoulets, false,
                        venteSimulee, VenteSimulationZootechnique.LOT_POUSSIN);
                double oeufsVendus = retirerLots(lotsOeufs, venteSimulee.getQteOeufs(), true,
                        venteSimulee, VenteSimulationZootechnique.LOT_OEUF);
                ventePouletsSimulee += reproductrices + poussinsVendus;
                venteOeufsSimulee += oeufsVendus;
                venteSimulee.setPouletsApres(fin + totalLots(lotsPoussins));
                venteSimulee.setOeufsApres(totalLots(lotsOeufs));
            }
            stockPoussins = totalLots(lotsPoussins);
            double besoin = echeance(p, d) ? p.getBesoinPoussins() : 0;
            double ecart = besoin > 0 ? stockPoussins - besoin : 0;
            if (besoin > 0) {
                retirerLots(lotsPoussins, Math.min(besoin, stockPoussins), false,
                        null, VenteSimulationZootechnique.LOT_POUSSIN);
                stockPoussins = totalLots(lotsPoussins);
            }
            effectif = fin;
            if (actif && !couvert)
                agesManquants.add(age);
            if (d.isBefore(debutAnnee) || d.isBefore(p.getDateDebut().toLocalDate()))
                continue;
            LignePrevisionZootechnique jour = new LignePrevisionZootechnique();
            jour.setLibelle(d.toString());
            jour.ajouter(Date.valueOf(d), age, debut, entree, mortTheo, mortReelle, vente,
                    fin, oeufs, oac, fertiles, poussins, besoin, ecart, ventePoussins,
                    stockPoussins, actif, couvert);
            jour.ajouterStocksSimules(ventePouletsSimulee, venteOeufsSimulee,
                    totalLots(lotsOeufs));
            jour.ajouterFinVieTheorique(finVieTheorique);
            r.getJours().add(jour);
            String km = d.getYear() + "-" + d.getMonthValue();
            LignePrevisionZootechnique lm = obtenir(mois, km,
                    capitaliser(dfs.getMonths()[d.getMonthValue() - 1]) + " " + d.getYear());
            lm.ajouter(Date.valueOf(d), age, debut, entree, mortTheo, mortReelle, vente,
                    fin, oeufs, oac, fertiles, poussins, besoin, ecart, ventePoussins,
                    stockPoussins, actif, couvert);
            lm.ajouterStocksSimules(ventePouletsSimulee, venteOeufsSimulee,
                    totalLots(lotsOeufs));
            lm.ajouterFinVieTheorique(finVieTheorique);
            String kd = cleDetail(p, d);
            String ld = libelleDetail(p, d, dfs);
            LignePrevisionZootechnique detail = obtenir(details, kd, ld);
            detail.ajouter(Date.valueOf(d), age, debut, entree, mortTheo,
                    mortReelle, vente, fin, oeufs, oac, fertiles, poussins, besoin, ecart,
                    ventePoussins, stockPoussins, actif, couvert);
            detail.ajouterStocksSimules(ventePouletsSimulee, venteOeufsSimulee,
                    totalLots(lotsOeufs));
            detail.ajouterFinVieTheorique(finVieTheorique);
        }
        r.getMois().addAll(mois.values());
        r.getDetails().addAll(details.values());
        if (!agesManquants.isEmpty())
            r.getAvertissements().add("Programme absent pour les semaines d'\u00e2ge : " + joindre(agesManquants)
                    + ". Aucune production ni mortalit\u00e9 th\u00e9orique n'a été inventée pour ces p\u00e9riodes.");
        if (ParametresPrevisionZootechnique.MODE_LOT.equals(p.getMode()))
            r.getAvertissements().add(
                    "Les mortalit\u00e9s r\u00e9elles viennent du suivi journalier et les ventes uniquement des ventes de reproductrices valid\u00e9es.");
        return r;
    }

    private LignePrevisionZootechnique obtenir(Map<String, LignePrevisionZootechnique> map, String cle,
            String libelle) {
        LignePrevisionZootechnique l = map.get(cle);
        if (l == null) {
            l = new LignePrevisionZootechnique();
            l.setLibelle(libelle);
            map.put(cle, l);
        }
        return l;
    }

    private String cleDetail(ParametresPrevisionZootechnique p, LocalDate d) {
        if (ParametresPrevisionZootechnique.FREQUENCE_JOUR.equals(p.getFrequence()))
            return d.toString();
        if (ParametresPrevisionZootechnique.FREQUENCE_MOIS.equals(p.getFrequence()))
            return d.getYear() + "-M" + d.getMonthValue();
        LocalDate lundi = d.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        return lundi.toString();
    }

    private String libelleDetail(ParametresPrevisionZootechnique p, LocalDate d, DateFormatSymbols dfs) {
        if (ParametresPrevisionZootechnique.FREQUENCE_JOUR.equals(p.getFrequence()))
            return d.toString();
        if (ParametresPrevisionZootechnique.FREQUENCE_MOIS.equals(p.getFrequence()))
            return capitaliser(dfs.getMonths()[d.getMonthValue() - 1]) + " " + d.getYear();
        int n = d.get(WeekFields.ISO.weekOfWeekBasedYear());
        LocalDate lundi = d.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        return "Semaine " + n + " (" + lundi + " au " + lundi.plusDays(6) + ")";
    }

    private double totalLots(List<LotInterne> lots) {
        double total = 0;
        for (LotInterne lot : lots) total += lot.quantite;
        return total;
    }

    private double retirerLots(List<LotInterne> lots, double demande, boolean lifo,
            VenteSimulationZootechnique vente, String typeStock) {
        double reste = Math.max(0, demande);
        double retire = 0;
        while (reste > 0.000001 && !lots.isEmpty()) {
            int index = lifo ? lots.size() - 1 : 0;
            LotInterne lot = lots.get(index);
            double pris = Math.min(reste, lot.quantite);
            lot.quantite -= pris;
            reste -= pris;
            retire += pris;
            if (vente != null && pris > 0)
                vente.getPrelevements().add(new VenteSimulationZootechnique.Prelevement(
                        typeStock, lot.reference, Date.valueOf(lot.date), pris, BigDecimal.ZERO));
            if (lot.quantite <= 0.000001) lots.remove(index);
        }
        return retire;
    }

    private double valeur(Map<LocalDate, Double> m, LocalDate d) {
        Double v = m.get(d);
        return v == null ? 0 : v;
    }

    private boolean echeance(ParametresPrevisionZootechnique p, LocalDate jour) {
        if (p.getBesoinPoussins() <= 0 || p.getDateDebut() == null) return false;
        LocalDate debut = p.getDateDebut().toLocalDate();
        if (jour.isBefore(debut)) return false;
        int n = p.getIntervalleFrequence();
        if (ParametresPrevisionZootechnique.FREQUENCE_JOUR.equals(p.getFrequence()))
            return ChronoUnit.DAYS.between(debut, jour) % n == 0;
        if (ParametresPrevisionZootechnique.FREQUENCE_SEMAINE.equals(p.getFrequence()))
            return ChronoUnit.DAYS.between(debut, jour) % (7L * n) == 0;
        for (LocalDate date = debut; !date.isAfter(jour); date = date.plusMonths(n))
            if (date.equals(jour)) return true;
        return false;
    }

    private double pourcentage(double v) {
        if (v <= 0)
            return 0;
        return v > 100 ? 1 : v / 100.0;
    }

    private boolean vide(String v) {
        return v == null || v.trim().isEmpty();
    }

    private String capitaliser(String v) {
        return v == null || v.isEmpty() ? v : Character.toUpperCase(v.charAt(0)) + v.substring(1);
    }

    private String joindre(Set<Integer> vals) {
        StringBuilder b = new StringBuilder();
        for (Integer v : vals) {
            if (b.length() > 0)
                b.append(", ");
            b.append(v);
        }
        return b.toString();
    }
}

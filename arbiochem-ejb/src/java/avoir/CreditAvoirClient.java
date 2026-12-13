package avoir;

import bean.CGenUtil;
import paiement.LiaisonPaiement;
import utilitaire.UtilDB;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/** Imputation d'un avoir client. Toutes les sommes sont exprimées en Ariary. */
public final class CreditAvoirClient {
    private static final BigDecimal ZERO = BigDecimal.ZERO.setScale(2);

    private CreditAvoirClient() {
    }

    public static final class Solde {
        public String id;
        public String idClient;
        public String idVente;
        public String idDevise;
        public int etat;
        public BigDecimal total = ZERO;
        public BigDecimal utilise = ZERO;
        public BigDecimal rembourse = ZERO;
        public BigDecimal disponible = ZERO;
    }

    private static BigDecimal money(BigDecimal value) {
        return (value == null ? ZERO : value).setScale(2, RoundingMode.HALF_UP);
    }

    private static BigDecimal positive(BigDecimal value) {
        return money(value).max(ZERO);
    }

    private static void lock(Connection c, String table, String id) throws Exception {
        String sql = "SELECT ID FROM " + table + " WHERE ID = ? FOR UPDATE";
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setString(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new Exception("Document inexistant : " + id);
            }
        }
    }

    /** Le montant non encaissé de la facture d'origine absorbe d'abord l'avoir. */
    public static Solde solde(Connection c, String idAvoir) throws Exception {
        String sql = "SELECT a.ID, a.IDCLIENT, a.IDVENTE, a.ETAT, "
                + "NVL(al.MONTANTTTCAR,0), NVL(v.MONTANTRESTE,0), "
                + "NVL(v.TAUXDECHANGE,1), NVL(al.IDDEVISE,'AR'), "
                + "NVL(v.MONTANTTTCAR,0) "
                + "FROM AVOIRFC a JOIN AVOIRFCLIB al ON al.ID=a.ID "
                + "LEFT JOIN VENTE_CPL_SANSAVOIR v ON v.ID=a.IDVENTE WHERE a.ID=?";
        Solde s = new Solde();
        BigDecimal detteOrigine;
        BigDecimal montantFacture;
        BigDecimal precedents = ZERO;
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setString(1, idAvoir);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new Exception("Avoir inexistant : " + idAvoir);
                s.id = rs.getString(1);
                s.idClient = rs.getString(2);
                s.idVente = rs.getString(3);
                s.etat = rs.getInt(4);
                s.total = money(rs.getBigDecimal(5));
                detteOrigine = money(rs.getBigDecimal(6)).multiply(money(rs.getBigDecimal(7)));
                s.idDevise = rs.getString(8);
                montantFacture = money(rs.getBigDecimal(9));
            }
        }
        if (s.idVente != null && !s.idVente.trim().isEmpty()) {
            String prior = "SELECT NVL(SUM(al.MONTANTTTCAR),0) FROM AVOIRFC a "
                    + "JOIN AVOIRFCLIB al ON al.ID=a.ID "
                    + "JOIN AVOIRFC actuel ON actuel.ID=? "
                    + "WHERE a.IDVENTE=actuel.IDVENTE AND a.ETAT>=11 "
                    + "AND (a.DATY<actuel.DATY OR (a.DATY=actuel.DATY AND a.ID<actuel.ID))";
            try (PreparedStatement ps = c.prepareStatement(prior)) {
                ps.setString(1, idAvoir);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    precedents = money(rs.getBigDecimal(1));
                }
            }
        } else {
            detteOrigine = ZERO;
        }
        String mouvements = "SELECT NVL(SUM(CASE WHEN ID2 IS NOT NULL THEN MONTANT ELSE 0 END),0), "
                + "NVL(SUM(CASE WHEN ID2 IS NULL THEN MONTANT ELSE 0 END),0) "
                + "FROM LIAISONPAIEMENT WHERE ID1=? AND ETAT>=11";
        try (PreparedStatement ps = c.prepareStatement(mouvements)) {
            ps.setString(1, idAvoir);
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                s.utilise = money(rs.getBigDecimal(1));
                s.rembourse = money(rs.getBigDecimal(2));
            }
        }
        BigDecimal montantEligible = s.idVente == null || s.idVente.trim().isEmpty()
                ? s.total : s.total.min(positive(montantFacture.subtract(precedents)));
        BigDecimal creditLibre = positive(montantEligible.subtract(
                positive(detteOrigine.subtract(precedents))));
        s.disponible = s.etat >= 11 ? positive(creditLibre.subtract(s.utilise).subtract(s.rembourse)) : ZERO;
        return s;
    }

    public static BigDecimal resteFacture(Connection c, String idVente) throws Exception {
        String sql = "SELECT v.ETAT, vm.IDDEVISE, vc.MONTANTRESTE "
                + "FROM VENTE v JOIN VENTEMONTANT vm ON vm.ID=v.ID "
                + "JOIN VENTE_CPL_SANSAVOIR vc ON vc.ID=v.ID WHERE v.ID=?";
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setString(1, idVente);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new Exception("Facture inexistante : " + idVente);
                if (rs.getInt(1) < 11) throw new Exception("La facture doit être validée.");
                if (!"AR".equalsIgnoreCase(rs.getString(2))) {
                    throw new Exception("Imputation en devise étrangère non prise en charge pour la facture " + idVente);
                }
                return positive(rs.getBigDecimal(3));
            }
        }
    }

    /** Plafond cumulatif des avoirs sur cette facture, en Ariary. */
    public static BigDecimal plafondFacture(Connection c, String idVente) throws Exception {
        String sql = "SELECT NVL(v.MONTANTTTCAR,0), NVL(cl.POURCENTAGEAVOIR,100), "
                + "(SELECT NVL(SUM(lp.MONTANT),0) FROM LIAISONPAIEMENT lp "
                + "JOIN AVOIRFC a ON a.ID=lp.ID1 "
                + "WHERE lp.ID2=v.ID AND lp.ETAT>=11) "
                + "FROM VENTE_CPL_SANSAVOIR v JOIN CLIENT cl ON cl.ID=v.IDCLIENT "
                + "WHERE v.ID=?";
        try (PreparedStatement ps = c.prepareStatement(sql)) {
            ps.setString(1, idVente);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new Exception("Facture inexistante : " + idVente);
                BigDecimal taux = rs.getBigDecimal(2);
                if (taux.signum() < 0 || taux.compareTo(new BigDecimal("100")) > 0) {
                    throw new Exception("Le pourcentage d'avoir client doit etre entre 0 et 100.");
                }
                BigDecimal plafond = money(rs.getBigDecimal(1).multiply(taux)
                        .divide(new BigDecimal("100"), 2, RoundingMode.HALF_UP));
                return positive(plafond.subtract(money(rs.getBigDecimal(3))));
            }
        }
    }

    public static List<Solde> disponibles(Connection c, String idClient) throws Exception {
        List<Solde> result = new ArrayList<Solde>();
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT ID FROM AVOIRFC WHERE IDCLIENT=? AND ETAT>=11 ORDER BY DATY,ID")) {
            ps.setString(1, idClient);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Solde s = solde(c, rs.getString(1));
                    if (s.disponible.signum() > 0
                            && "AR".equalsIgnoreCase(s.idDevise)) result.add(s);
                }
            }
        }
        return result;
    }

    /** Une ligne par avoir et facture. Le verrou évite toute surconsommation concurrente. */
    public static BigDecimal imputer(String idAvoir, String idVente, BigDecimal demande,
                                      String utilisateur, Connection connexion) throws Exception {
        boolean proprietaire = connexion == null;
        Connection c = proprietaire ? new UtilDB().GetConn() : connexion;
        try {
            if (proprietaire) c.setAutoCommit(false);
            else if (c.getAutoCommit()) throw new Exception("Une transaction JDBC est nécessaire.");
            if (idAvoir == null || idAvoir.trim().isEmpty()
                    || idVente == null || idVente.trim().isEmpty()) {
                throw new Exception("Sélectionnez un avoir et une facture.");
            }
            if (demande != null && money(demande).signum() <= 0) {
                throw new Exception("Le montant à imputer doit être positif.");
            }
            lock(c, "AVOIRFC", idAvoir);
            lock(c, "VENTE", idVente);
            Solde avoir = solde(c, idAvoir);
            if (!"AR".equalsIgnoreCase(avoir.idDevise)) {
                throw new Exception("Imputation en devise étrangère non prise en charge pour l'avoir " + idAvoir);
            }
            if (avoir.etat < 11 || avoir.disponible.signum() <= 0) {
                throw new Exception("Avoir non validé ou sans solde disponible.");
            }
            BigDecimal reste = resteFacture(c, idVente);
            if (reste.signum() <= 0) throw new Exception("La facture est déjà soldée.");
            try (PreparedStatement ps = c.prepareStatement("SELECT IDCLIENT FROM VENTE WHERE ID=?")) {
                ps.setString(1, idVente);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    if (!avoir.idClient.equalsIgnoreCase(rs.getString(1))) {
                        throw new Exception("L'avoir et la facture appartiennent à des clients différents.");
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT COUNT(*) FROM LIAISONPAIEMENT WHERE ID1=? AND ID2=? AND ETAT>=11")) {
                ps.setString(1, idAvoir);
                ps.setString(2, idVente);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    if (rs.getInt(1) > 0) throw new Exception("Cet avoir a déjà été imputé à cette facture.");
                }
            }
            BigDecimal montant = avoir.disponible.min(reste).min(plafondFacture(c, idVente));
            if (demande != null) montant = montant.min(money(demande));
            if (montant.signum() <= 0) throw new Exception("Aucun montant imputable.");
            LiaisonPaiement paiement = new LiaisonPaiement();
            paiement.setId1(idAvoir);
            paiement.setId2(idVente);
            paiement.setMontant(montant.doubleValue());
            paiement.createObject(utilisateur, c);
            paiement.validerObject(utilisateur, c);
            try (PreparedStatement ps = c.prepareStatement(
                    "UPDATE LIAISONPAIEMENT SET DATY=SYSDATE WHERE ID=?")) {
                ps.setString(1, paiement.getId());
                ps.executeUpdate();
            }
            if (proprietaire) c.commit();
            return montant;
        } catch (Exception e) {
            if (proprietaire) c.rollback();
            throw e;
        } finally {
            if (proprietaire) c.close();
        }
    }
}

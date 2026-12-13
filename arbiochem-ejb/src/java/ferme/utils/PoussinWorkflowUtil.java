package ferme.utils;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

public final class PoussinWorkflowUtil {
    public static final int ETAT_VALIDE = 11;
    private PoussinWorkflowUtil() { }

    public static double nombre(Connection c, String sql, Object... params) throws Exception {
        PreparedStatement ps = c.prepareStatement(sql);
        try {
            for (int i=0;i<params.length;i++) ps.setObject(i+1, params[i]);
            ResultSet rs = ps.executeQuery();
            try { return rs.next() ? rs.getDouble(1) : 0; } finally { rs.close(); }
        } finally { ps.close(); }
    }

    public static String texte(Connection c, String sql, Object... params) throws Exception {
        PreparedStatement ps = c.prepareStatement(sql);
        try {
            for (int i=0;i<params.length;i++) ps.setObject(i+1, params[i]);
            ResultSet rs = ps.executeQuery();
            try { return rs.next() ? rs.getString(1) : null; } finally { rs.close(); }
        } finally { ps.close(); }
    }

    public static java.sql.Date date(Connection c, String sql, Object... params) throws Exception {
        PreparedStatement ps = c.prepareStatement(sql);
        try {
            for (int i=0;i<params.length;i++) ps.setObject(i+1, params[i]);
            ResultSet rs = ps.executeQuery();
            try { return rs.next() ? rs.getDate(1) : null; } finally { rs.close(); }
        } finally { ps.close(); }
    }

    public static void exigerDateApres(Connection c, java.sql.Date dateOperation, String sqlDateAntecedent,
            String idAntecedent, String libelleOperation, String libelleAntecedent) throws Exception {
        java.sql.Date dateAntecedent = date(c, sqlDateAntecedent, idAntecedent);
        if (dateAntecedent == null)
            throw new Exception("Date de " + libelleAntecedent + " introuvable");
        if (dateOperation.before(dateAntecedent))
            throw new Exception("La date de " + libelleOperation + " ne peut pas \u00eatre ant\u00e9rieure \u00e0 la date de "
                    + libelleAntecedent + " (" + dateAntecedent + ")");
    }

    public static void exigerValide(Connection c, String table, String id, String libelle) throws Exception {
        if (id == null || id.trim().isEmpty()) throw new Exception(libelle + " obligatoire");
        double n = nombre(c, "select count(*) from " + table + " where id=? and etat=?", id, ETAT_VALIDE);
        if (n == 0) throw new Exception(libelle + " inexistant ou non valid\u00e9");
    }

    public static void exigerCompartiment(Connection c, String idBatiment, String idParquet) throws Exception {
        if (idBatiment == null || idBatiment.trim().isEmpty() || idParquet == null || idParquet.trim().isEmpty())
            throw new Exception("Le b\u00e2timent et le parquet sont obligatoires");
        double n = nombre(c, "select count(*) from batimentdetail where idmere=? and idparquet=?", idBatiment, idParquet);
        if (n == 0) throw new Exception("Le parquet n'appartient pas au b\u00e2timent s\u00e9lectionn\u00e9");
    }

    public static void exigerCompartimentPourLot(Connection c, String idBatiment, String idParquet, String idLot) throws Exception {
        exigerCompartiment(c, idBatiment, idParquet);
        if (idLot == null || idLot.trim().isEmpty())
            throw new Exception("Le lot est obligatoire pour occuper un compartiment");
        double autresLots = nombre(c,
                "select count(*) from v_occupation_parquet where idbatiment=? and idparquet=? and qteoccupee>0 and idlot<>?",
                idBatiment, idParquet, idLot);
        if (autresLots > 0)
            throw new Exception("Le compartiment " + idBatiment + " / " + idParquet
                    + " est d\u00e9j\u00e0 occup\u00e9 par un autre lot");
    }

    public static double occupationLot(Connection c, String idBatiment, String idParquet, String idLot) throws Exception {
        return nombre(c, "select nvl(sum(qteoccupee),0) from v_occupation_parquet where idbatiment=? and idparquet=? and idlot=?", idBatiment, idParquet, idLot);
    }
}

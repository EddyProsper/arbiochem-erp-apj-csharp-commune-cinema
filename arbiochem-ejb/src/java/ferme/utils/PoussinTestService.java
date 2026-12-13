package ferme.utils;

import java.sql.Connection;
import java.sql.PreparedStatement;
import utilitaire.UtilDB;

/** Outils de remise a zero reserves aux tests du projet universitaire. */
public final class PoussinTestService {
    private PoussinTestService() { }

    private static int executer(Connection c, String sql, String id) throws Exception {
        PreparedStatement ps = c.prepareStatement(sql);
        try {
            ps.setString(1, id);
            return ps.executeUpdate();
        } finally {
            ps.close();
        }
    }

    public static int supprimerChaineCommande(String idCommande) throws Exception {
        if (idCommande == null || idCommande.trim().isEmpty())
            throw new Exception("Commande obligatoire");
        Connection c = new UtilDB().GetConn();
        try {
            c.setAutoCommit(false);
            if (PoussinWorkflowUtil.nombre(c, "select count(*) from commandepoussin where id=?", idCommande) == 0)
                throw new Exception("Commande poussin introuvable");

            String placements = "select p.id from placementcompartiment p join receptionpoussinsite s on s.id=p.idreceptionsite join receptionpoussinaeroport a on a.id=s.idreceptionaeroport where a.idcommandepoussin=?";
            String sites = "select s.id from receptionpoussinsite s join receptionpoussinaeroport a on a.id=s.idreceptionaeroport where a.idcommandepoussin=?";
            String aeroports = "select id from receptionpoussinaeroport where idcommandepoussin=?";
            int total = 0;
            total += executer(c, "delete from triagebatimentparquetdetail where idmere in (select t.id from triagebatimentparquet t where t.idplacement in (" + placements + "))", idCommande);
            total += executer(c, "delete from triagebatimentparquet where idplacement in (" + placements + ")", idCommande);
            total += executer(c, "delete from placementcompartimentdetail where idmere in (" + placements + ")", idCommande);
            total += executer(c, "delete from placementcompartiment where id in (" + placements + ")", idCommande);
            total += executer(c, "delete from receptionpoussinsitedetail where idmere in (" + sites + ")", idCommande);
            total += executer(c, "delete from receptionpoussinsite where id in (" + sites + ")", idCommande);
            total += executer(c, "delete from receptionpoussinaeroportdetail where idmere in (" + aeroports + ")", idCommande);
            total += executer(c, "delete from receptionpoussinaeroport where idcommandepoussin=?", idCommande);
            total += executer(c, "delete from commandepoussin where id=?", idCommande);
            c.commit();
            return total;
        } catch (Exception e) {
            c.rollback();
            throw e;
        } finally {
            c.close();
        }
    }

    public static int viderOccupationsInitiales() throws Exception {
        Connection c = new UtilDB().GetConn();
        try {
            c.setAutoCommit(false);
            PreparedStatement ps = c.prepareStatement(
                    "update batimentdetail set effectif=0,idlot=null where nvl(effectif,0)<>0 or idlot is not null");
            int n;
            try { n = ps.executeUpdate(); } finally { ps.close(); }
            c.commit();
            return n;
        } catch (Exception e) {
            c.rollback();
            throw e;
        } finally {
            c.close();
        }
    }
}

package ferme.placementcompartiment;

import bean.ClassMAPTable;
import bean.ClassMere;
import ferme.utils.PoussinWorkflowUtil;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import utilitaire.UtilDB;

public class PlacementCompartiment extends ClassMere {
    private String id, idReceptionSite, idLot;
    private Date daty;
    private int etat;

    public PlacementCompartiment() throws Exception {
        setNomTable("PLACEMENTCOMPARTIMENT");
        setNomClasseFille("ferme.placementcompartiment.PlacementCompartimentDetail");
        setLiaisonFille("idMere");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        preparePk("PC", "GETSEQPLACEMENTCOMPARTIMENT");
        setId(makePK(c));
    }

    @Override
    public String getTuppleID() {
        return id;
    }

    @Override
    public String getAttributIDName() {
        return "id";
    }

    @Override
    public String getNomClasseFille() {
        return "ferme.placementcompartiment.PlacementCompartimentDetail";
    }

    @Override
    public String getLiaisonFille() {
        return "idMere";
    }

    private void verifier(Connection c, boolean modification) throws Exception {
        if (daty == null)
            throw new Exception("La date de placement est obligatoire");
        PoussinWorkflowUtil.exigerValide(c, "RECEPTIONPOUSSINSITE", idReceptionSite, "La r\u00e9ception site");
        PoussinWorkflowUtil.exigerDateApres(c, daty, "select daty from receptionpoussinsite where id=?",
                idReceptionSite, "placement", "r\u00e9ception site");
        idLot = PoussinWorkflowUtil.texte(c, "select idlot from receptionpoussinsite where id=?", idReceptionSite);
        double vivant = PoussinWorkflowUtil.nombre(c,
                "select nvl(sum(d.qte),0) from receptionpoussinsitedetail d where d.idmere=? and d.sante>0",
                idReceptionSite);
        PlacementCompartimentDetail[] ds = (PlacementCompartimentDetail[]) getFille();
        if (ds == null || ds.length == 0)
            throw new Exception("Au moins une ligne de placement est obligatoire");
        double total = 0;
        for (PlacementCompartimentDetail d : ds) {
            d.verifierValeurs(c);
            total += d.getQte();
            PoussinWorkflowUtil.exigerCompartimentPourLot(c, d.getIdBatiment(), d.getIdParquet(), idLot);
        }
        double deja = modification ? PoussinWorkflowUtil.nombre(c,
                "select nvl(sum(d.qte),0) from placementcompartiment p join placementcompartimentdetail d on d.idmere=p.id where p.idreceptionsite=? and p.etat<>0 and p.id<>?",
                idReceptionSite, id)
                : PoussinWorkflowUtil.nombre(c,
                        "select nvl(sum(d.qte),0) from placementcompartiment p join placementcompartimentdetail d on d.idmere=p.id where p.idreceptionsite=? and p.etat<>0",
                        idReceptionSite);
        if (deja + total > vivant)
            throw new Exception(
                    "Le placement d\u00e9passe la quantit\u00e9 vivante disponible (" + (vivant - deja) + ")");
    }

    @Override
    public ClassMAPTable createObject(String u, Connection c) throws Exception {
        boolean f = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            f = true;
        }
        try {
            verifier(c, false);
            return super.createObject(u, c);
        } finally {
            if (f)
                c.close();
        }
    }

    @Override
    public int updateObject(String u, Connection c) throws Exception {
        boolean f = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            f = true;
        }
        try {
            verifier(c, true);
            return super.updateObject(u, c);
        } finally {
            if (f)
                c.close();
        }
    }

    @Override
    public Object validerObject(String u, Connection c) throws Exception {
        boolean f = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            f = true;
        }
        try {
            String reception = PoussinWorkflowUtil.texte(c,
                    "select idreceptionsite from placementcompartiment where id=?", id);
            PoussinWorkflowUtil.exigerValide(c, "RECEPTIONPOUSSINSITE", reception, "La r\u00e9ception site");
            PoussinWorkflowUtil.exigerDateApres(c,
                    PoussinWorkflowUtil.date(c, "select daty from placementcompartiment where id=?", id),
                    "select daty from receptionpoussinsite where id=?", reception, "placement", "r\u00e9ception site");
            String lot = PoussinWorkflowUtil.texte(c, "select idlot from placementcompartiment where id=?", id);
            PreparedStatement ps = c.prepareStatement(
                    "select idbatiment,idparquet from placementcompartimentdetail where idmere=? group by idbatiment,idparquet");
            ps.setString(1, id);
            ResultSet rs = ps.executeQuery();
            boolean ligne = false;
            while (rs.next()) {
                ligne = true;
                PoussinWorkflowUtil.exigerCompartimentPourLot(c, rs.getString(1), rs.getString(2), lot);
            }
            rs.close();
            ps.close();
            if (!ligne)
                throw new Exception("Aucun d\u00e9tail de placement");
            return super.validerObject(u, c);
        } finally {
            if (f)
                c.close();
        }
    }

    public String getId() {
        return id;
    }

    public void setId(String v) {
        id = v;
    }

    public String getIdReceptionSite() {
        return idReceptionSite;
    }

    public void setIdReceptionSite(String v) {
        idReceptionSite = v;
    }

    public String getIdLot() {
        return idLot;
    }

    public void setIdLot(String v) {
        idLot = v;
    }

    public Date getDaty() {
        return daty;
    }

    public void setDaty(Date v) {
        daty = v;
    }

    public int getEtat() {
        return etat;
    }

    public void setEtat(int v) {
        etat = v;
    }
}

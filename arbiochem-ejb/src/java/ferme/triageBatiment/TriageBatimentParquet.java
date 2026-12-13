package ferme.triageBatiment;

import bean.ClassMAPTable;
import bean.ClassMere;
import ferme.utils.PoussinWorkflowUtil;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import utilitaire.UtilDB;

public class TriageBatimentParquet extends ClassMere {
    private String id, idlot, idPlacement, idBatimentSource, idParquetSource;
    private Date daty;
    private int dispomale, dispofemelle, etat;

    public TriageBatimentParquet() throws Exception {
        setNomTable("TRIAGEBATIMENTPARQUET");
        setNomClasseFille("ferme.triageBatiment.TriageBatimentParquetDetail");
        setLiaisonFille("idmere");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        preparePk("TB", "getseq_triagebatimentparquet");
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
        return "ferme.triageBatiment.TriageBatimentParquetDetail";
    }

    @Override
    public String getLiaisonFille() {
        return "idmere";
    }

    private void verifierWorkflow(Connection c) throws Exception {
        if (daty == null)
            throw new Exception("La date du tri est obligatoire");
        PoussinWorkflowUtil.exigerValide(c, "PLACEMENTCOMPARTIMENT", idPlacement, "Le placement");
        PoussinWorkflowUtil.exigerDateApres(c, daty, "select daty from placementcompartiment where id=?",
                idPlacement, "triage", "placement");
        String lot = PoussinWorkflowUtil.texte(c, "select idlot from placementcompartiment where id=?", idPlacement);
        if (idlot == null || idlot.trim().isEmpty())
            idlot = lot;
        if (!idlot.equals(lot))
            throw new Exception("Le lot du tri ne correspond pas au placement");
        PoussinWorkflowUtil.exigerCompartiment(c, idBatimentSource, idParquetSource);
        if (PoussinWorkflowUtil.nombre(c,
                "select count(*) from placementcompartimentdetail where idmere=? and idbatiment=? and idparquet=?",
                idPlacement, idBatimentSource, idParquetSource) == 0)
            throw new Exception("Le compartiment source n'appartient pas au placement s\u00e9lectionn\u00e9");
        double disponible = PoussinWorkflowUtil.occupationLot(c, idBatimentSource, idParquetSource, idlot);
        TriageBatimentParquetDetail[] ds = (TriageBatimentParquetDetail[]) getFille();
        if (ds == null || ds.length == 0)
            throw new Exception("Au moins une ligne de tri est obligatoire");
        double total = 0;
        for (TriageBatimentParquetDetail d : ds) {
            d.verifierValeurs(c);
            total += d.getQte();
            if (!idBatimentSource.equals(d.getIdBatimentDestination())
                    || !idParquetSource.equals(d.getIdParquetDestination())) {
                PoussinWorkflowUtil.exigerCompartimentPourLot(c, d.getIdBatimentDestination(),
                        d.getIdParquetDestination(), idlot);
            }
        }
        if (total > disponible)
            throw new Exception("La quantit\u00e9 tri\u00e9e (" + total + ") d\u00e9passe la quantit\u00e9 source ("
                    + disponible + ")");
    }

    @Override
    public ClassMAPTable createObject(String u, Connection c) throws Exception {
        boolean f = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            f = true;
        }
        try {
            verifierWorkflow(c);
            return super.createObject(u, c);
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
            String p = PoussinWorkflowUtil.texte(c, "select idplacement from triagebatimentparquet where id=?", id);
            PoussinWorkflowUtil.exigerValide(c, "PLACEMENTCOMPARTIMENT", p, "Le placement");
            PoussinWorkflowUtil.exigerDateApres(c,
                    PoussinWorkflowUtil.date(c, "select daty from triagebatimentparquet where id=?", id),
                    "select daty from placementcompartiment where id=?", p, "triage", "placement");
            double somme = PoussinWorkflowUtil.nombre(c,
                    "select nvl(sum(qte),0) from triagebatimentparquetdetail where idmere=?", id);
            double dispo = PoussinWorkflowUtil.nombre(c,
                    "select nvl(max(v.qteoccupee),0) from triagebatimentparquet t left join v_occupation_parquet v on v.idbatiment=t.idbatimentsource and v.idparquet=t.idparquetsource and v.idlot=t.idlot where t.id=?",
                    id);
            if (somme <= 0 || somme > dispo)
                throw new Exception("La quantit\u00e9 du tri d\u00e9passe la quantit\u00e9 source disponible");
            PreparedStatement ps = c.prepareStatement(
                    "select nvl(d.idbatimentdestination,d.idbatiment),nvl(d.idparquetdestination,d.idparquet),sum(d.qte) from triagebatimentparquetdetail d join triagebatimentparquet t on t.id=d.idmere where d.idmere=? and (nvl(d.idbatimentdestination,d.idbatiment)<>t.idbatimentsource or nvl(d.idparquetdestination,d.idparquet)<>t.idparquetsource) group by nvl(d.idbatimentdestination,d.idbatiment),nvl(d.idparquetdestination,d.idparquet)");
            ps.setString(1, id);
            ResultSet rs = ps.executeQuery();
            String lot = PoussinWorkflowUtil.texte(c, "select idlot from triagebatimentparquet where id=?", id);
            while (rs.next())
                PoussinWorkflowUtil.exigerCompartimentPourLot(c, rs.getString(1), rs.getString(2), lot);
            rs.close();
            ps.close();
            return super.validerObject(u, c);
        } finally {
            if (f)
                c.close();
        }
    }

    public double getDisponnible(String lot, String sexe, Connection c) throws Exception {
        return getDisponnibleLib(lot, sexe, ferme.utils.ConstanteFerme.qualiteConforme, c);
    }

    public double getDisponnibleLib(String lot, String sexe, String qualite, Connection c) throws Exception {
        boolean f = false;
        if (c == null) {
            c = new UtilDB().GetConn();
            f = true;
        }
        try {
            return PoussinWorkflowUtil.nombre(c,
                    "select nvl(sum(qte),0) from qte_dispo_lot_sexe_qualitelib where idlot=? and idsexe=? and idqualite=?",
                    lot, sexe, qualite);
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

    public Date getDaty() {
        return daty;
    }

    public void setDaty(Date v) {
        daty = v;
    }

    public String getIdlot() {
        return idlot;
    }

    public void setIdlot(String v) {
        idlot = v;
    }

    public int getDispomale() {
        return dispomale;
    }

    public void setDispomale(int v) {
        dispomale = v;
    }

    public int getDispofemelle() {
        return dispofemelle;
    }

    public void setDispofemelle(int v) {
        dispofemelle = v;
    }

    public int getEtat() {
        return etat;
    }

    public void setEtat(int v) {
        etat = v;
    }

    public String getIdPlacement() {
        return idPlacement;
    }

    public void setIdPlacement(String v) {
        idPlacement = v;
    }

    public String getIdBatimentSource() {
        return idBatimentSource;
    }

    public void setIdBatimentSource(String v) {
        idBatimentSource = v;
    }

    public String getIdParquetSource() {
        return idParquetSource;
    }

    public void setIdParquetSource(String v) {
        idParquetSource = v;
    }
}

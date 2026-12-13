package ferme.placementcompartiment;

import bean.ClassFille;
import ferme.utils.PoussinWorkflowUtil;
import java.sql.Connection;

public class PlacementCompartimentDetail extends ClassFille {
    private String id, idMere, idBatiment, idParquet;
    private double qte;

    public PlacementCompartimentDetail() throws Exception {
        setNomTable("PLACEMENTCOMPARTIMENTDETAIL");
        setNomClasseMere("ferme.placementcompartiment.PlacementCompartiment");
        setLiaisonMere("idMere");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        preparePk("PCD", "GETSEQPLACEMENTCOMPARTDET");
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
    public String getNomClasseMere() {
        return "ferme.placementcompartiment.PlacementCompartiment";
    }

    @Override
    public String getLiaisonMere() {
        return "idMere";
    }

    public void verifierValeurs(Connection c) throws Exception {
        if (qte <= 0)
            throw new Exception("La quantit\u00e9 plac\u00e9e doit \u00eatre sup\u00e9rieure \u00e0 z\u00e9ro");
        PoussinWorkflowUtil.exigerCompartiment(c, idBatiment, idParquet);
    }

    @Override
    public void controler(Connection c) throws Exception {
        super.controler(c);
        verifierValeurs(c);
    }

    public String getId() {
        return id;
    }

    public void setId(String v) {
        id = v;
    }

    public String getIdMere() {
        return idMere;
    }

    public void setIdMere(String v) {
        idMere = v;
    }

    public String getIdBatiment() {
        return idBatiment;
    }

    public void setIdBatiment(String v) {
        idBatiment = v;
    }

    public String getIdParquet() {
        return idParquet;
    }

    public void setIdParquet(String v) {
        idParquet = v;
    }

    public double getQte() {
        return qte;
    }

    public void setQte(double v) {
        qte = v;
    }
}

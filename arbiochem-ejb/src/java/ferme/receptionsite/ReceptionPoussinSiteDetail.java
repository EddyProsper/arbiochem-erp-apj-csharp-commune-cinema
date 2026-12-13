package ferme.receptionsite;

import bean.ClassFille;
import java.sql.Connection;

public class ReceptionPoussinSiteDetail extends ClassFille {
    private String id, idMere;
    private int sante;
    private double qte;

    public ReceptionPoussinSiteDetail() throws Exception {
        setNomTable("RECEPTIONPOUSSINSITEDETAIL");
        setNomClasseMere("ferme.receptionsite.ReceptionPoussinSite");
        setLiaisonMere("idMere");
    }

    @Override
    public void construirePK(Connection c) throws Exception {
        preparePk("RPSD", "GETSEQRECEPTIONPOUSSINSITEDET");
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
        return "ferme.receptionsite.ReceptionPoussinSite";
    }

    @Override
    public String getLiaisonMere() {
        return "idMere";
    }

    public void verifierValeurs() throws Exception {
        if (sante < 0 || sante > 10)
            throw new Exception("La sant\u00e9 doit \u00eatre comprise entre 0 et 10");
        if (qte <= 0)
            throw new Exception("La quantit\u00e9 doit \u00eatre sup\u00e9rieure \u00e0 z\u00e9ro");
    }

    @Override
    public void controler(Connection c) throws Exception {
        super.controler(c);
        verifierValeurs();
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

    public int getSante() {
        return sante;
    }

    public void setSante(int v) {
        sante = v;
    }

    public double getQte() {
        return qte;
    }

    public void setQte(double v) {
        qte = v;
    }
}

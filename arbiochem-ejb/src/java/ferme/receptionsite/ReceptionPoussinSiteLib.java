package ferme.receptionsite;

public class ReceptionPoussinSiteLib extends ReceptionPoussinSite {
    private String idReceptionAeroportLib, idLotLib, etatLib;
    private double qteRecueAeroport, qteMorte, qteVivante;

    public ReceptionPoussinSiteLib() throws Exception {
        setNomTable("RECEPTIONPOUSSINSITE_LIB");
    }

    public String getIdReceptionAeroportLib() {
        return idReceptionAeroportLib;
    }

    public void setIdReceptionAeroportLib(String v) {
        idReceptionAeroportLib = v;
    }

    public String getIdLotLib() {
        return idLotLib;
    }

    public void setIdLotLib(String v) {
        idLotLib = v;
    }

    public String getEtatLib() {
        return etatLib;
    }

    public void setEtatLib(String v) {
        etatLib = v;
    }

    public double getQteRecueAeroport() {
        return qteRecueAeroport;
    }

    public void setQteRecueAeroport(double v) {
        qteRecueAeroport = v;
    }

    public double getQteMorte() {
        return qteMorte;
    }

    public void setQteMorte(double v) {
        qteMorte = v;
    }

    public double getQteVivante() {
        return qteVivante;
    }

    public void setQteVivante(double v) {
        qteVivante = v;
    }
}

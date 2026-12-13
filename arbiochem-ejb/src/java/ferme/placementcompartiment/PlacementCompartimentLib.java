package ferme.placementcompartiment;

public class PlacementCompartimentLib extends PlacementCompartiment {
    private String idReceptionSiteLib, idLotLib, etatLib;
    private double qtePlacee;

    public PlacementCompartimentLib() throws Exception {
        setNomTable("PLACEMENTCOMPARTIMENT_LIB");
    }

    public String getIdReceptionSiteLib() {
        return idReceptionSiteLib;
    }

    public void setIdReceptionSiteLib(String v) {
        idReceptionSiteLib = v;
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

    public double getQtePlacee() {
        return qtePlacee;
    }

    public void setQtePlacee(double v) {
        qtePlacee = v;
    }
}

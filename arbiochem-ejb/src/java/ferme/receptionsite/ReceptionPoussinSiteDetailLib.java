package ferme.receptionsite;

public class ReceptionPoussinSiteDetailLib extends ReceptionPoussinSiteDetail {
    private String santeLib;

    public ReceptionPoussinSiteDetailLib() throws Exception {
        setNomTable("RECEPTIONPOUSSINSITEDETAIL_LIB");
    }

    public String getSanteLib() {
        return santeLib;
    }

    public void setSanteLib(String v) {
        santeLib = v;
    }
}

package ferme.commandepoussin;

public class CommandePoussinLib extends CommandePoussin {
    private String idFournisseurLib, idSoucheLib, idLotLib, etatLib;
    private double qteMorteAeroport;

    public CommandePoussinLib() throws Exception {
        setNomTable("COMMANDEPOUSSIN_LIB");
    }

    public String getIdFournisseurLib() {
        return idFournisseurLib;
    }

    public void setIdFournisseurLib(String v) {
        idFournisseurLib = v;
    }

    public String getIdSoucheLib() {
        return idSoucheLib;
    }

    public void setIdSoucheLib(String v) {
        idSoucheLib = v;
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

    public double getQteMorteAeroport() {
        return qteMorteAeroport;
    }

    public void setQteMorteAeroport(double v) {
        qteMorteAeroport = v;
    }
}

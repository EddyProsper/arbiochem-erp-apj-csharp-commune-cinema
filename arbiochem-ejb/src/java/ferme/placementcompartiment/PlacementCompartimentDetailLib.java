package ferme.placementcompartiment;

public class PlacementCompartimentDetailLib extends PlacementCompartimentDetail {
    private String idBatimentLib, idParquetLib, idLot;

    public PlacementCompartimentDetailLib() throws Exception {
        setNomTable("PLACEMENTCOMPARTIMENTDETAIL_LIB");
    }

    public String getIdBatimentLib() {
        return idBatimentLib;
    }

    public void setIdBatimentLib(String v) {
        idBatimentLib = v;
    }

    public String getIdParquetLib() {
        return idParquetLib;
    }

    public void setIdParquetLib(String v) {
        idParquetLib = v;
    }

    public String getIdLot() {
        return idLot;
    }

    public void setIdLot(String v) {
        idLot = v;
    }
}
